#!/usr/bin/env python3
"""Verify the Pelican benchmark with Python 3.10+ and export the public Pi v3 session."""
import argparse
import base64
import collections
import csv
import hashlib
import json
from pathlib import Path
import re
import sys

HERE = Path(__file__).resolve().parent


def check(ok, message):
    if not ok:
        raise SystemExit("Verification failed: " + message)


def digest(blob):
    return hashlib.sha256(blob).hexdigest()


def file_digest(file):
    h = hashlib.sha256()
    with file.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def parse(name):
    return json.loads((HERE / name).read_bytes())


def rows(name):
    with (HERE / name).open(encoding="utf-8") as f:
        return [json.loads(line) for line in f]


def csv_rows(name):
    with (HERE / name).open(encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def verify_files():
    sums = (HERE / "SHA256SUMS").read_text(encoding="utf-8").splitlines()
    for line in sums:
        expected, name = line.split("  ", 1)
        file = (HERE / name).resolve()
        check(file.is_relative_to(HERE) and file.is_file(), name)
        check(file_digest(file) == expected, name)
    print(f"{len(sums)} packaged file checksums verified.")


def session_bytes():
    inline = HERE / "trace/pi-session.jsonl"
    detached = HERE / "trace/records.jsonl"
    if detached.is_file():
        source = detached.read_bytes()

        def image(match):
            p = HERE / "trace" / match[1].decode("ascii")
            data = p.read_bytes()
            check(data.startswith(b"\x89PNG\r\n\x1a\n"), p.name)
            return b'"data":"' + base64.b64encode(data) + b'"'

        source, n = re.subn(rb'"data":"@pi-image:(images/[0-9]{2}\.png)"', image, source)
        check(n == 46 and b"@pi-image:" not in source, "image reconstruction")
        if inline.is_file():
            check(file_digest(inline) == digest(source), "inline session differs")
    else:
        source = inline.read_bytes()
    expected = (HERE / "trace/pi-session.sha256").read_text().split()[0]
    meta = parse("trace/provenance.json")
    check(digest(source) == expected == meta["published_sha256"], "public session checksum")
    check(len(source) == meta["published_bytes"], "session length")
    return source


def verify_run(source):
    session = list(map(json.loads, source.splitlines()))
    info = parse("stats/summary.json")
    check(len(session) == info["pi_records"] == 666, "record count")
    check(session[0]["version"] == 3 and session[0]["type"] == "session", "Pi header")
    check(len(set(r["id"] for r in session)) == len(session), "duplicate record ID")
    for pos in range(2, len(session)):
        check(session[pos]["parentId"] == session[pos - 1]["id"], f"record {pos + 1} parent")
    msgs = [r["message"] for r in session if r["type"] == "message"]
    prompts = [m["content"][0]["text"].encode() for m in msgs if m["role"] == "user"]
    check(prompts == [(HERE / name).read_bytes() for name in
                      ("prompt.txt", "feedback-1.txt", "feedback-2.txt")], "user messages")
    check(digest(prompts[0]) == info["prompt"]["sha256"], "brief")
    pending = {}
    calls = errors = images = 0
    for m in msgs:
        if m["role"] == "assistant":
            for b in m["content"]:
                if b["type"] == "toolCall":
                    check(b["id"] not in pending, "duplicate open tool")
                    pending[b["id"]] = b["name"]
                    calls += 1
        if m["role"] == "toolResult":
            check(pending.pop(m["toolCallId"], None) == m["toolName"], "unmatched result")
            errors += int(m["isError"])
            for part in m["content"]:
                if part["type"] == "image":
                    png = base64.b64decode(part["data"], validate=True)
                    check(png.startswith(b"\x89PNG\r\n\x1a\n"), "invalid image")
                    images += 1
    check(not pending and (calls, errors, images) == (333, 18, 46), "tool counts")
    traffic = rows("trace/traffic.jsonl")
    posts = [r for r in traffic if r["kind"] == "post"]
    responses = [r for r in traffic if r["kind"] == "ok"]
    requests = csv_rows("stats/requests.csv")
    check(len(posts) == len(responses) == len(requests) == 327, "request counts")
    check(all(r["status"] == 200 for r in responses), "response status")
    check(all(all(p[k] == v for k, v in info["settings"].items()) for p in posts), "sampling")
    timings = [r["timings"] for r in responses]
    grouped = collections.defaultdict(list)
    for i, (entry, response) in enumerate(zip(requests, responses), 1):
        uid = int(entry["pi_record"])
        check(int(entry["request"]) == i and 0 < uid <= len(session), "CSV mapping")
        check(int(entry["output_tokens"]) == response["usage"]["completion_tokens"], "request output")
        check(int(entry["input_tokens"]) == response["usage"]["prompt_tokens"], "request input")
        grouped[uid].append(response)
    compactions = 0
    for i, record in enumerate(session, 1):
        m = record.get("message", {})
        if record["type"] == "compaction":
            compactions += 1
            usage = record["usage"]
            check(len(grouped[i]) == 2, "compaction requests")
        elif m.get("role") == "assistant":
            usage = m["usage"]
            check(len(grouped[i]) == 1, "assistant request")
        else:
            check(i not in grouped, "unexpected model request")
            continue
        check(sum(r["usage"]["completion_tokens"] for r in grouped[i]) == usage["output"],
              f"completion at record {i}")
    check(compactions == 1, "auto-compaction")
    output = sum(t["predicted_n"] for t in timings)
    decode = 1000 * (output - len(timings)) / sum(t["predicted_ms"] for t in timings)
    accepted = 100 * sum(t["spec_accepted"] for t in timings) / sum(t["spec_drafted"] for t in timings)
    check(output == 291210 == info["generated_tokens"], "generated token count")
    check(round(decode, 3) == info["decode_tps"], "decode rate")
    check(round(accepted, 4) == info["acceptance_pct"], "MTP acceptance")
    check(sum(t["cache_n"] for t in timings) == info["cached_tokens"], "cached input")
    check(sum(t["prompt_n"] for t in timings) == info["new_tokens"], "fresh input")
    for file, key in [("demo/pelican", "program"), ("demo/preview.mp4", "preview")]:
        f = HERE / file
        if f.is_file():
            print(f"{file} size: {f.stat().st_size:,} bytes")
            if file_digest(f) != info[key]["sha256"]:
                print("Local rebuild differs from the original release. Check your toolchain.")
    print(f"Pi v3: {len(session)} records, {calls} tool calls, {images} PNG reads, {errors} tool errors.")
    print(f"{len(requests)} requests, {output:,} generated tokens, {decode:.3f} tok/s, {accepted:.2f}% MTP.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--export", type=Path, help="write a new self-contained public Pi session JSONL")
    args = parser.parse_args()
    verify_files()
    source = session_bytes()
    verify_run(source)
    if args.export:
        with args.export.open("xb") as f:
            f.write(source)
        print(f"Wrote {args.export} ({len(source):,} bytes).")
    print("Public session SHA-256", digest(source))


if __name__ == "__main__":
    try:
        main()
    except (OSError, KeyError, ValueError) as exc:
        sys.exit(f"Cannot verify the package: {exc}")

