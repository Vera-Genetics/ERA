#!/usr/bin/env python3
"""Build the evidence index from eradb.org's public API.

Writes three things, all generated, never edited by hand:

  server/curation/README.md   every Evidence Item, grouped by type, with its review status
  server/curation/evidence.csv the same, one row per item, including who reviewed it and why
  README.md                   a summary and the latest items, between the evidence markers

Content comes from the site, which is loaded from the YAML files in server/curation/; each row
links back to the file that holds its paper. Review status (submitted, accepted, rejected, by
whom and when) exists only in the database, so this is how it reaches the repository: the
history of evidence.csv is the public record of every review.

Prints a one-line-per-change summary (for the commit message) when an item's status changed
since the last run. Standard library only, so it runs on a bare CI runner.

    python3 scripts/evidence_index.py [--api https://eradb.org/api/graphql]
"""

import argparse
import csv
import io
import json
import os
import re
import sys
import urllib.request
from collections import Counter, defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CURATION = os.path.join(ROOT, "server", "curation")
INDEX_MD = os.path.join(CURATION, "README.md")
INDEX_CSV = os.path.join(CURATION, "evidence.csv")
ROOT_README = os.path.join(ROOT, "README.md")
SITE = "https://eradb.org"
START = "<!-- evidence:start -->"
END = "<!-- evidence:end -->"
LATEST = 8

TYPES = ["LONGEVITY", "PHYSIOLOGY", "MOLECULAR", "SAFETY"]

ITEMS_QUERY = """
query($after: String) {
  evidenceItems(first: 100, after: $after, status: ALL) {
    pageInfo { hasNextPage endCursor }
    nodes {
      id status evidenceType evidenceDirection significance evidenceLevel evidenceRating
      species tissue ageGroup causalTest curationOrigin
      clock { name }
      molecularProfile { name }
      source { citation citationId sourceType publicationYear }
      submissionEvent { createdAt originatingUser { username } }
      acceptanceEvent { createdAt originatingUser { username } }
      rejectionEvent { createdAt originatingUser { username } }
    }
  }
}
"""

NOTES_QUERY = """
query($after: String) {
  activities(first: 100, after: $after, activityType: [MODERATE_EVIDENCE_ITEM]) {
    pageInfo { hasNextPage endCursor }
    nodes { createdAt note subject { ... on EvidenceItem { id } } }
  }
}
"""

CSV_FIELDS = [
    "eid", "status", "paper", "pmid", "file", "intervention", "evidence_type", "direction",
    "significance", "level", "rating", "species", "tissue", "age_group", "causal_test", "clock",
    "curation_origin", "submitted_by", "submitted_at", "reviewed_by", "reviewed_at",
    "review_note", "url",
]


def graphql(api, query, key):
    """Fetch every page of a connection."""
    nodes, after = [], None
    while True:
        body = json.dumps({"query": query, "variables": {"after": after}}).encode()
        req = urllib.request.Request(
            api, data=body, headers={"Content-Type": "application/json",
                                     "User-Agent": "era-evidence-index"})
        with urllib.request.urlopen(req, timeout=60) as resp:
            data = json.load(resp)
        if data.get("errors"):
            sys.exit(f"GraphQL error: {data['errors']}")
        conn = data["data"][key]
        nodes += conn["nodes"]
        if not conn["pageInfo"]["hasNextPage"]:
            return nodes
        after = conn["pageInfo"]["endCursor"]


def files_by_pmid():
    """Map each PubMed ID to the curation file that owns it (the `source: id:` field)."""
    out = {}
    for name in sorted(os.listdir(CURATION)):
        if not name.endswith(".yml"):
            continue
        with open(os.path.join(CURATION, name), encoding="utf-8") as f:
            text = f.read()
        m = re.search(r"^source:\s*\n(?:\s+.*\n)*?\s+id:\s*\"?(\d+)\"?", text, re.M)
        if m:
            out[m.group(1)] = name
    return out


def human(value):
    if value is None:
        return ""
    if value == "NA":
        return "N/A"
    return value.replace("_", " ").capitalize()


def day(event):
    return event["createdAt"][:10] if event else ""


def user(event):
    return (event.get("originatingUser") or {}).get("username", "") if event else ""


def rows(items, notes, pmid_files):
    out = []
    for it in items:
        src = it.get("source") or {}
        pmid = src.get("citationId", "") if src.get("sourceType") == "PUBMED" else ""
        review = it.get("acceptanceEvent") or it.get("rejectionEvent")
        out.append({
            "eid": it["id"],
            "status": it["status"].lower(),
            "paper": src.get("citation", ""),
            "year": src.get("publicationYear") or 0,
            "pmid": pmid,
            "file": pmid_files.get(pmid, ""),
            "intervention": (it.get("molecularProfile") or {}).get("name", ""),
            "evidence_type": it["evidenceType"],
            "direction": human(it.get("evidenceDirection")),
            "significance": human(it.get("significance")),
            "level": it.get("evidenceLevel") or "",
            "rating": it.get("evidenceRating") or "",
            "species": it.get("species") or "",
            "tissue": it.get("tissue") or "",
            "age_group": human(it.get("ageGroup")),
            "causal_test": human(it.get("causalTest")),
            "clock": (it.get("clock") or {}).get("name", ""),
            "curation_origin": human(it.get("curationOrigin")),
            "submitted_by": user(it.get("submissionEvent")),
            "submitted_at": day(it.get("submissionEvent")),
            "reviewed_by": user(review),
            "reviewed_at": day(review),
            "review_note": notes.get(it["id"], "") if it.get("rejectionEvent") else "",
            "url": f"{SITE}/evidence/{it['id']}",
        })
    return sorted(out, key=lambda r: r["eid"])


def cell(text):
    return str(text).replace("|", "\\|").replace("\n", " ")


def status_cell(r):
    if r["status"] == "accepted":
        return f"✅ Accepted by {r['reviewed_by']}, {r['reviewed_at']}"
    if r["status"] == "rejected":
        note = f": {cell(r['review_note'])}" if r["review_note"] else ""
        return f"❌ Rejected by {r['reviewed_by']}, {r['reviewed_at']}{note}"
    return "🟡 Awaiting review"


def paper_cell(r, prefix):
    name = f"[{cell(r['paper'])}]({prefix}{r['file']})" if r["file"] else cell(r["paper"])
    if r["pmid"]:
        name += f"<br>[PMID {r['pmid']}](https://pubmed.ncbi.nlm.nih.gov/{r['pmid']}/)"
    return name


def summary(data):
    counts = Counter(r["status"] for r in data)
    papers = len({r["pmid"] or r["paper"] for r in data})
    return (f"**{len(data)} Evidence Items from {papers} papers: "
            f"{counts['accepted']} accepted, {counts['submitted']} awaiting review, "
            f"{counts['rejected']} rejected.**")


def index_md(data):
    out = [
        "# Curated evidence",
        "",
        "<!-- Generated by scripts/evidence_index.py from eradb.org. Do not edit by hand. -->",
        "",
        summary(data),
        "",
        "Every Evidence Item on [eradb.org](https://eradb.org), grouped by type. The paper links",
        "open the YAML file that holds it; the EID opens the item on the site, where editors",
        "review it. Updated daily. The same data, with reviewers and rejection reasons, is in",
        "[`evidence.csv`](evidence.csv), and the history of that file is the record of every",
        "review.",
        "",
        "How to read and review these: [CURATION.md](../../CURATION.md). To become an editor:",
        "[issue #36](https://github.com/Vera-Genetics/ERA/issues/36).",
        "",
    ]
    by_type = defaultdict(list)
    for r in data:
        by_type[r["evidence_type"]].append(r)
    for t in TYPES + sorted(set(by_type) - set(TYPES)):
        group = sorted(by_type.get(t, []), key=lambda r: (r["year"], r["paper"], r["eid"]))
        if not group:
            continue
        clock = t == "MOLECULAR"
        out += [f"## {human(t)} ({len(group)})", ""]
        head = ["EID", "Paper", "Intervention", "Species, tissue", "Age group", "Finding",
                "Level", "Causal test"] + (["Clock"] if clock else []) + ["Review"]
        out += ["| " + " | ".join(head) + " |", "|" + "---|" * len(head)]
        for r in group:
            row = [
                f"[EID{r['eid']}]({r['url']})",
                paper_cell(r, ""),
                cell(r["intervention"]),
                f"*{cell(r['species'])}*, {cell(r['tissue'])}",
                r["age_group"],
                f"{r['direction']}: {r['significance']}",
                f"{r['level']} ({r['rating']}★)" if r["rating"] else r["level"],
                r["causal_test"],
            ] + ([cell(r["clock"]) or "none"] if clock else []) + [status_cell(r)]
            out.append("| " + " | ".join(row) + " |")
        out.append("")
    orphans = [r for r in data if not r["file"]]
    if orphans:
        out += [
            "## On the site without a curation file",
            "",
            "These items were entered before the YAML files existed, or through the web form.",
            "Their content lives only in the database until someone writes the file; see",
            "[CURATION.md](../../CURATION.md#loading-evidence-from-yaml).",
            "",
        ]
        out += [f"- [EID{r['eid']}]({r['url']}): {cell(r['paper'])}"
                + (f", PMID {r['pmid']}" if r["pmid"] else "") for r in orphans]
        out.append("")
    return "\n".join(out)


def root_section(data):
    latest = sorted(data, key=lambda r: (r["submitted_at"], r["eid"]), reverse=True)[:LATEST]
    out = [
        START,
        "<!-- Generated by scripts/evidence_index.py. Do not edit by hand. -->",
        "",
        summary(data),
        "",
        "Latest additions:",
        "",
        "| EID | Paper | Species, tissue | Type | Finding | Level | Review |",
        "|---|---|---|---|---|---|---|",
    ]
    for r in latest:
        out.append("| " + " | ".join([
            f"[EID{r['eid']}]({r['url']})",
            paper_cell(r, "server/curation/"),
            f"*{cell(r['species'])}*, {cell(r['tissue'])}",
            human(r["evidence_type"]),
            f"{r['direction']}: {r['significance']}",
            r["level"],
            status_cell(r),
        ]) + " |")
    out += [
        "",
        f"**[See all {len(data)} Evidence Items →](server/curation/README.md)** · "
        "[Download as CSV](server/curation/evidence.csv) · "
        "[Become an editor](https://github.com/Vera-Genetics/ERA/issues/36)",
        END,
    ]
    return "\n".join(out)


def write_csv(data):
    buf = io.StringIO()
    w = csv.DictWriter(buf, fieldnames=CSV_FIELDS, extrasaction="ignore", lineterminator="\n")
    w.writeheader()
    for r in data:
        w.writerow({**r, "evidence_type": human(r["evidence_type"])})
    return buf.getvalue()


def previous_status():
    if not os.path.exists(INDEX_CSV):
        return {}
    with open(INDEX_CSV, encoding="utf-8") as f:
        return {int(r["eid"]): r for r in csv.DictReader(f)}


def changes(old, data):
    lines = []
    for r in data:
        before = old.get(r["eid"])
        if before is None:
            if old:
                lines.append(f"EID{r['eid']} added ({r['paper']})")
        elif before["status"] != r["status"]:
            who = f" by {r['reviewed_by']}" if r["reviewed_by"] else ""
            lines.append(f"EID{r['eid']} {r['status']}{who} ({r['paper']})")
    gone = set(old) - {r["eid"] for r in data}
    lines += [f"EID{e} no longer on the site" for e in sorted(gone)]
    return lines


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--api", default=f"{SITE}/api/graphql")
    args = ap.parse_args()

    items = graphql(args.api, ITEMS_QUERY, "evidenceItems")
    notes = {}
    for a in sorted(graphql(args.api, NOTES_QUERY, "activities"), key=lambda a: a["createdAt"]):
        if a.get("subject") and a["subject"].get("id") and a.get("note"):
            notes[a["subject"]["id"]] = a["note"]
    data = rows(items, notes, files_by_pmid())
    if not data:
        sys.exit("The API returned no Evidence Items; refusing to overwrite the index.")

    old = previous_status()
    with open(INDEX_MD, "w", encoding="utf-8") as f:
        f.write(index_md(data) + "\n")
    with open(INDEX_CSV, "w", encoding="utf-8") as f:
        f.write(write_csv(data))

    with open(ROOT_README, encoding="utf-8") as f:
        readme = f.read()
    if START not in readme or END not in readme:
        sys.exit(f"README.md has no {START} ... {END} block to fill.")
    pre, rest = readme.split(START, 1)
    post = rest.split(END, 1)[1]
    with open(ROOT_README, "w", encoding="utf-8") as f:
        f.write(pre + root_section(data) + post)

    for line in changes(old, data):
        print(line)


if __name__ == "__main__":
    main()
