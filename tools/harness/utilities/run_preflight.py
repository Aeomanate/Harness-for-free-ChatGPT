#!/usr/bin/env python3
"""Read indexed instructions and task inputs, then write fresh revision-bound receipts."""
from __future__ import annotations
import argparse, hashlib, json, re, subprocess, sys, tempfile, uuid
from pathlib import Path
LINK=re.compile(r"\]\(([^)]+)\)")
REQUIRED={"README.md","AGENTS.md",".ai/README.md",".ai/standards/README.md",".ai/workflows/README.md"}
def fail(message):
 print(f"[preflight] ERROR: {message}",file=sys.stderr); raise SystemExit(2)
def links(text):
 out=[]
 for raw in LINK.findall(text):
  value=raw.strip().split("#",1)[0]
  if not value or value.startswith(("http://","https://","mailto:")): continue
  if value.startswith("/"): fail(f"absolute mandatory-index link: {value}")
  out.append(value)
 return out
def mandatory_links(index):
 lines=index.read_text(encoding="utf-8").splitlines()
 start=next((i for i,x in enumerate(lines) if x.strip()=="## Mandatory reading before any response or repository action"),None)
 if start is None: fail(f"mandatory reading section missing: {index}")
 end=next((i for i in range(start+1,len(lines)) if lines[i].startswith("## ")),len(lines))
 return links("\n".join(lines[start:end]))
def safe_file(root,rel):
 parts=Path(rel).parts
 if not rel or Path(rel).is_absolute() or "\\" in rel or any(x in ("",".","..") for x in parts): fail(f"unsafe source path: {rel}")
 p=root/rel
 if p.is_symlink() or not p.exists(): fail(f"required source missing or symlinked: {root.name}/{rel}")
 p=p.resolve()
 if root not in p.parents or not p.is_file(): fail(f"source escapes repository or is not a file: {root.name}/{rel}")
 return p
def git(root,*args):
 p=subprocess.run(["git","-C",str(root),*args],text=True,capture_output=True)
 if p.returncode: fail(f"Git command failed in {root}: git {' '.join(args)}")
 return p.stdout.strip()
def discover(root,task,extras):
 root=root.resolve()
 if git(root,"rev-parse","--show-toplevel")!=str(root): fail(f"root is not a top-level Git worktree: {root}")
 safe_file(root,"INDEX.md")
 for rel in REQUIRED: safe_file(root,rel)
 order=["INDEX.md"]+mandatory_links(root/"INDEX.md")
 if not REQUIRED.issubset(set(order)): fail("root index omits mandatory entrypoints: "+", ".join(sorted(REQUIRED-set(order))))
 for rel in REQUIRED: safe_file(root,rel)
 order += links((root/".ai/standards/README.md").read_text(encoding="utf-8"))
 order += links((root/".ai/workflows/README.md").read_text(encoding="utf-8"))
 unique=list(dict.fromkeys(order)); result=[]
 for rel in unique: result.append((re.sub(r"[^A-Za-z0-9._:-]","-",f"{root.name}-{rel}"),rel,safe_file(root,rel)))
 if task: result.append((f"{root.name}-active-task",task,safe_file(root,task)))
 for item in extras:
  if "=" not in item: fail(f"--source requires ID=relative-path: {item}")
  sid,rel=item.split("=",1)
  if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._:-]{0,127}",sid): fail(f"invalid source ID: {sid}")
  result.append((sid,rel,safe_file(root,rel)))
 ids=[x[0] for x in result]
 if len(ids)!=len(set(ids)): fail(f"duplicate source identifier in {root}")
 return result
def external(items):
 result=[]
 for item in items:
  parts=item.split("=",2)
  if len(parts)!=3: fail(f"--external-source requires ID=LABEL=absolute-path: {item}")
  sid,label,raw=parts; path=Path(raw)
  if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._:-]{0,127}",sid): fail(f"invalid external source ID: {sid}")
  if not path.is_absolute() or path.is_symlink() or not path.is_file(): fail(f"external source missing, unreadable or symlinked: {label}")
  result.append((sid,label,path.resolve()))
 if len({x[0] for x in result})!=len(result): fail("duplicate external source identifier")
 return result
def emit(root_name,label,path):
 data=path.read_bytes()
 try: content=data.decode("utf-8")
 except UnicodeDecodeError: fail(f"source is not UTF-8 text; use a format-aware reader: {root_name}/{label}")
 print(f"\n===== PREFLIGHT SOURCE: {root_name}/{label} =====")
 sys.stdout.write(content)
 if content and not content.endswith("\n"): sys.stdout.write("\n")
 sys.stdout.flush()
 return hashlib.sha256(data).hexdigest()
def main():
 p=argparse.ArgumentParser(description=__doc__)
 p.add_argument("--root",default="."); p.add_argument("--paired-root",action="append",default=[])
 p.add_argument("--task-record"); p.add_argument("--source",action="append",default=[])
 p.add_argument("--external-source",action="append",default=[]); p.add_argument("--receipt-dir",default="snapshot")
 a=p.parse_args(); roots=[Path(a.root).resolve(),*(Path(x).resolve() for x in a.paired_root)]
 if len(set(roots))!=len(roots): fail("repository roots must be unique")
 tool=Path(__file__).resolve().with_name("record_preflight_receipt.sh")
 if not tool.is_file(): fail("record_preflight_receipt.sh is missing beside this runner")
 d=Path(a.receipt_dir)
 if d.is_absolute() or any(x in ("",".","..") for x in d.parts) or "\\" in a.receipt_dir: fail(f"unsafe receipt directory: {a.receipt_dir}")
 receipt_paths=[]
 for root in roots:
  old=root/d/"preflight-receipt.json"
  if old.is_symlink(): fail(f"refusing to replace receipt symlink: {old}")
  old.unlink(missing_ok=True)
  receipt_paths.append(old)
 sets=[]
 for i,root in enumerate(roots): sets.append((root,discover(root,a.task_record if i==0 else None,a.source if i==0 else [])))
 ext=external(a.external_source)
 if ext: sets[0][1].extend(ext)
 invocation=uuid.uuid4().hex
 print(f"[preflight] invocation={invocation} repositories={len(sets)}")
 for (root,sources),receipt_path in zip(sets,receipt_paths):
  records=[]
  for sid,label,path in sources:
   digest=emit(root.name,label,path)
   if path.is_relative_to(root):
    records.append({"id":sid,"path":path.relative_to(root).as_posix(),"required":True,"read_status":"opened","expected_sha256":digest,"label":label})
   else:
    records.append({"id":sid,"external_path":str(path),"required":True,"read_status":"opened","expected_sha256":digest,"label":label})
  manifest={"schema_version":1,"revision":git(root,"rev-parse","HEAD"),"invocation_id":invocation,"sources":records}
  with tempfile.NamedTemporaryFile("w",encoding="utf-8",suffix=".json",delete=False) as f:
   json.dump(manifest,f,ensure_ascii=False,indent=2); f.write("\n"); mp=Path(f.name)
  env=__import__("os").environ.copy(); env["HARNESS_WORKSPACE_ROOT"]=str(root)
  result=subprocess.run(["bash",str(tool),"--manifest",str(mp),"--output",receipt_path.relative_to(root).as_posix()],cwd=root,env=env,text=True,capture_output=True)
  mp.unlink(missing_ok=True)
  if result.stdout: sys.stdout.write(result.stdout)
  if result.stderr: sys.stderr.write(result.stderr)
  if result.returncode: fail(f"receipt generation failed for {root.name}; preflight incomplete")
  print(f"[preflight] complete repository={root.name} receipt={receipt_path.relative_to(root)} invocation={invocation}")
 return 0
if __name__=="__main__": raise SystemExit(main())
