BlobStoredSizeRule => {
    id: "blob-stored-size-rule",
    assumed: "`Blob.Length` before CalcFields of a stored row's Blob field with Compressed = true and content that is not empty is, from the 29 series on, 4 bytes plus the length of the content as a raw deflate stream (zlib-ng, level 6), for every content and however it was written. In the 27 and 28 series Windows and Linux store other sizes for the same content, so a content the corpus does not pin has an unknown size of at least 7 (the size of a content of one byte): a comparison that this decides answers, and every use that would show the number refuses. Not through this entry: the contents whose size the corpus pins, a comparison of `Length` with the literal 0, a Blob without content, a temporary row and a field with Compressed = false.",
    tests: "No Microsoft test: an outside suite (al-runner issue 6924) reads the size of a stored text.",
    probe: "corpus PR 2813 (merged 2026-12-25, not in the pinned corpus yet; head 25bf97ad503496848464c3e1abebb19e34441fe7), codeunit \"LT PnA Blob Length\", Blob_LengthBeforeCalcFields_*: 46 cells, on Linux with the same numbers in the 27, 28 and 29 series; the 14 that Windows stores in another size in the 27 and 28 series run in the 29 series only (texts, the same letter, random letters and bytes up to 40000, XML, a call stack text; written by Insert, by Modify, in two writes, assigned from a temporary record, rewritten shorter). For the 29 series the pinned numbers of corpus:\"LT PnA Blob Length\"/Length_ByStoredSize agree on Windows. The difference between the hosts in the 27 and 28 series: the header of corpus:\"LT BSS Probe\".",
    awaiting: Awaiting {
        issues: &[11854, 6924],
        cases: &[r#"corpus-pr2813:"LT PnA Blob Length""#],
        since: "2026-12-25",
    },
}
