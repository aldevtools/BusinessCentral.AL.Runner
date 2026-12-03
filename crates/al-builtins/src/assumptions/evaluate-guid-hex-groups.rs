EvaluateGuidHexGroups => {
    id: "evaluate-guid-hex-groups",
    assumed: "`Evaluate` into a Guid local variable of the routine's `var` section or a `var` Guid parameter (al-sema `lower/evaluate_id.rs`, `System.EvaluateLocalVariable#1`), without a number or with number 0 or 9, with the result used or as a statement, reads the hex-group text of .NET Guid.ToString(\"X\") (al-builtins `evaluate/guid_hex_groups.rs`): blanks around the text dropped, `{`, three groups, `,{`, eight bytes, `}}`, each part prefixed `0x` or `0X` (mixed allowed), hex digits in either case, one blank after every comma or no blank inside the braces. The first group has 1 to 8 digits, the second 1 to 4, or 5 of which the first is dropped, the third 1 to 4, each byte 1 or 2; a short part is zero-padded. Format number 10 and every other text keep the readers of `evaluate.rs`: the measured rejected texts (no prefix on a part, missing braces, parentheses, another number of groups or bytes, 9 digits in the first group, 3 in a byte, a non-hex digit, an empty part, semicolons) are rejected there as BC does (false, or the InvalidGuidFormat error as a statement); the texts not measured (a blank after the inner brace, after some commas only, two blanks after a comma, 6 or more digits in the second group, 5 or more in the third) keep main's answer. A record field, a global, a value parameter, a return value, an array element and a FieldRef keep the readers of `evaluate.rs`.",
    tests: "No Microsoft test. The repro of al-runner issue 10049 (an outside reporter): `{0x6B1F3C2E,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}` gives true and `{6B1F3C2E-8D4A-4F6B-9A1E-91550C0DE001}`.",
    probe: "Corpus PR 1863 (open), tests/al-language/format-evaluate/EvaluateGuidHexGroups.al: Guid_HexGroups_Prefix (:54), Guid_HexGroups_Shapes (:94), Guid_Plain_Controls (:146); equal on the local BC of each of the three tested majors.",
    awaiting: Awaiting {
        issues: &[10049],
        cases: &[r#"corpus-pr1863:"SSX Evaluate Guid""#],
        since: "2026-12-02",
    },
}
