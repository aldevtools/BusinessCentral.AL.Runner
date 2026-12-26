//! Which reports run .NET code in the culture of their format region: only those whose every line of code stands in a place that
//! corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion measures ([`region_culture_report`]).
//!
//! The whole report or nothing: a number that one trigger writes in de-DE (`1234,5`) and another reads in en-US becomes 12345,
//! where the runner without any region culture gives BC's 1234.5.

use super::body_members;
use al_syntax::{SyntaxKind, SyntaxNode, ast};

/// Whether `obj` is a processing-only report without a request page that has the region de-DE, as its property or set in
/// OnPreReport (de-DE or en-GB there), and has code in OnPreReport and OnAfterGetRecord only. Any other member (a column, another
/// trigger, a procedure, labels, a request page), another region, `CurrReport.Language` and a report named in its code make it
/// another report. al-vm `reports/dotnet_culture.rs` decides by the start of the run.
pub(super) fn region_culture_report(obj: &ast::Object) -> bool {
    let (mut processing_only, mut no_page, mut region) = (false, false, false);
    for m in body_members(obj.syntax()) {
        if let Some(p) = ast::Property::cast(m.clone()) {
            let value = p.value_text();
            let value = value.trim();
            match p.name().to_ascii_lowercase().as_str() {
                "processingonly" => processing_only = value.eq_ignore_ascii_case("true"),
                "userequestpage" => no_page = value.eq_ignore_ascii_case("false"),
                "formatregion" if value == "'de-DE'" => region = true,
                "caption" | "applicationarea" | "usagecategory" => {}
                _ => return false,
            }
        } else if let Some(s) = ast::Section::cast(m.clone()) {
            if !s.name().eq_ignore_ascii_case("dataset") || !body_members(s.syntax()).iter().all(item_measured) {
                return false;
            }
        } else if let Some(r) = trigger(&m, "OnPreReport") {
            let Some(sets) = region_setters(&r) else { return false };
            region |= sets;
        } else if m.kind() != SyntaxKind::VarSection || names_report(&m) {
            return false;
        }
    }
    processing_only && no_page && region
}

/// A data item with properties, OnAfterGetRecord and data items of the same kind, and nothing else.
fn item_measured(item: &SyntaxNode) -> bool {
    ast::Section::cast(item.clone()).is_some_and(|s| s.name().eq_ignore_ascii_case("dataitem"))
        && body_members(item).iter().all(|m| {
            ast::Property::cast(m.clone()).is_some()
                || trigger(m, "OnAfterGetRecord").is_some_and(|t| region_setters(&t) == Some(false))
                || item_measured(m)
        })
}

fn trigger(node: &SyntaxNode, name: &str) -> Option<SyntaxNode> {
    ast::Routine::cast(node.clone())
        .filter(|r| r.is_trigger() && r.name().eq_ignore_ascii_case(name))
        .map(|_| node.clone())
}

/// Whether the code of `node` sets `FormatRegion`; `None` when it does so with anything but the two measured texts, reads it,
/// uses a `Language` member or names a report.
fn region_setters(node: &SyntaxNode) -> Option<bool> {
    let tokens = tokens(node);
    let at = |i: usize| tokens.get(i).map_or("", String::as_str);
    let mut sets = false;
    for (i, t) in tokens.iter().enumerate() {
        match t.to_ascii_lowercase().as_str() {
            "formatregion" => {
                let ends = at(i + 3) == ";" || at(i + 3).eq_ignore_ascii_case("end");
                if at(i + 1) != ":=" || !matches!(at(i + 2), "'de-DE'" | "'en-GB'") || !ends {
                    return None;
                }
                sets = true;
            }
            "report" => return None,
            "language" if i > 0 && at(i - 1) == "." => return None,
            _ => {}
        }
    }
    Some(sets)
}

fn names_report(node: &SyntaxNode) -> bool {
    tokens(node).iter().any(|t| t.eq_ignore_ascii_case("report"))
}

fn tokens(node: &SyntaxNode) -> Vec<String> {
    node.descendants_with_tokens()
        .filter_map(|e| e.into_token())
        .filter(|t| !t.kind().is_trivia())
        .map(|t| t.text().to_string())
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    const HEAD: &str = "ProcessingOnly = true; UseRequestPage = false;";

    fn measured(body: &str) -> bool {
        let src = format!("report 50000 R {{ {body} }}");
        let parse = al_syntax::parse(&src, &Default::default());
        let file = ast::SourceFile::cast(parse.syntax()).unwrap();
        region_culture_report(&file.objects().next().unwrap())
    }

    fn with(property: &str, item: &str, pre: &str, rest: &str) -> bool {
        measured(&format!(
            "{HEAD} {property} dataset {{ dataitem(Row; Integer) {{ {item} }} }} trigger OnPreReport() begin {pre} end; {rest}"
        ))
    }

    const DE: &str = "FormatRegion = 'de-DE';";
    const ROW: &str = "DataItemTableView = where(Number = const(1)); trigger OnAfterGetRecord() begin Foo(); end;";

    #[test]
    fn the_two_reports_of_the_corpus_test_run_in_their_region() {
        assert!(with(
            DE,
            ROW,
            "Foo(); CurrReport.FormatRegion := 'en-GB'; Foo();",
            "var T: Codeunit X;"
        ));
        assert!(with(
            "",
            ROW,
            "Foo(); CurrReport.FormatRegion := 'de-DE'; Foo();",
            "var T: Codeunit X;"
        ));
        assert!(with(DE, ROW, "Foo()", ""));
    }

    #[test]
    fn any_other_place_of_code_or_region_makes_it_another_report() {
        assert!(!with("", ROW, "Foo();", ""), "no region");
        assert!(!with("FormatRegion = 'fr-FR';", ROW, "", ""));
        assert!(!with(DE, ROW, "CurrReport.FormatRegion := 'pl-PL';", ""));
        assert!(!with(DE, ROW, "CurrReport.FormatRegion := R;", ""));
        assert!(!with(DE, ROW, "if CurrReport.FormatRegion = '' then;", ""));
        assert!(!with(DE, ROW, "CurrReport.Language := 1031;", ""));
        assert!(!with(DE, ROW, "Report.Run(5);", ""));
        assert!(!with(DE, ROW, "", "var R: Report X;"));
        assert!(!with(DE, ROW, "", "trigger OnPostReport() begin end;"));
        assert!(!with(DE, ROW, "", "local procedure P() begin end;"));
        assert!(!with(DE, "column(N; Number) { }", "", ""));
        assert!(!with(DE, "trigger OnPreDataItem() begin end;", "", ""));
        assert!(!with(
            DE,
            "trigger OnAfterGetRecord() begin CurrReport.FormatRegion := 'en-GB'; end;",
            "",
            ""
        ));
        assert!(
            !measured("ProcessingOnly = true; FormatRegion = 'de-DE';"),
            "a request page"
        );
    }
}
