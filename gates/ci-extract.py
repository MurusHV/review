#!/usr/bin/env python3
"""从 GitHub Actions workflow 中提取某个 step 的 `run:` 块原文（供门禁同源复现与反向自证）。

用法: ci-extract.py <workflow.yml> <step name>
输出: 该 step 的 run 块（已去掉 10 空格缩进），写到 stdout。
说明: 解析器与 review/run-gates.sh 内嵌版本保持同一规则；只支持本仓库的
      「  - name: / run: | / run: 单行」结构，遇到不支持的结构以退出码 78 报错，
      不静默返回空块（空块会被下游误判为「步骤无断言」）。
"""
import re
import sys


def extract(path: str, wanted: str) -> str:
    lines = open(path, encoding="utf-8").read().splitlines()
    step, run, i = None, None, 0
    while i < len(lines):
        line = lines[i]
        m = re.match(r"^\s{6}- name:\s*(.+?)\s*$", line)
        if m:
            step = m.group(1).strip("'\"")
            i += 1
            continue
        if step != wanted:
            i += 1
            continue
        if re.match(r"^\s{8}run:\s*\|\s*$", line):
            i += 1
            block = []
            while i < len(lines):
                cur = lines[i]
                if cur.strip() == "":
                    block.append("")
                    i += 1
                    continue
                if len(cur) - len(cur.lstrip(" ")) >= 10:
                    block.append(cur[10:])
                    i += 1
                    continue
                break
            run = "\n".join(block) + "\n"
            break
        m2 = re.match(r"^\s{8}run:\s*(\S.*)$", line)
        if m2:
            run = m2.group(1) + "\n"
            break
        if re.match(r"^\s{8}uses:\s*\S+", line):
            sys.stderr.write("该 step 使用 uses:，没有 run 块\n")
            return ""
        i += 1
    if run is None:
        sys.stderr.write(f"未找到 step 的可执行块: {wanted}\n")
        raise SystemExit(78)
    return run


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.stderr.write(__doc__)
        raise SystemExit(64)
    sys.stdout.write(extract(sys.argv[1], sys.argv[2]))
