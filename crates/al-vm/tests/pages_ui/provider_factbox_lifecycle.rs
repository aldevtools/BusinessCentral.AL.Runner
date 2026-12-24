//! An `Editable = false` part linked through a Provider that shows no row does not select a blank-key detail
//! (corpus:"LT PX Provider Outside FB"/ExtContent_OpenEditGoToKey).
//! A CardPart as the linked part there and a new host with such a chain are refused: refusal plumbing.

use al_testkit::{refusal, run, text};

const SOURCE: &str = r#"
table 69970 "PF Head" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { } } }
table 69971 "PF Line"
{
    fields { field(1; "Doc No."; Code[10]) { } field(2; "Line No."; Integer) { } }
    keys { key(PK; "Doc No.", "Line No.") { } }
}
table 69972 "PF Detail"
{
    fields { field(1; "Line Ref"; Integer) { } field(2; Note; Text[30]) { } }
    keys { key(PK; "Line Ref") { } }
}
codeunit 69973 "PF Log"
{
    SingleInstance = true;
    var Entries: Text;
    procedure Add(Value: Text) begin Entries += Value + '|'; end;
    procedure Take(): Text var Result: Text; begin Result := Entries; Clear(Entries); exit(Result); end;
}
page 69974 "PF Lines"
{
    PageType = ListPart; SourceTable = "PF Line";
    layout { area(Content) { repeater(R) { field(LineNo; Rec."Line No.") { } } } }
    trigger OnAfterGetCurrRecord() var Log: Codeunit "PF Log"; begin Log.Add('line=' + Format(Rec."Line No.")); end;
}
page 69975 "PF Details"
{
    PageType = CardPart; SourceTable = "PF Detail";
    layout { area(Content) { field(Note; Rec.Note) { } } }
    trigger OnAfterGetCurrRecord() var Log: Codeunit "PF Log"; begin Log.Add('detail=' + Rec.Note); end;
}
page 69976 "PF Host"
{
    PageType = Card; SourceTable = "PF Head";
    layout
    {
        area(Content) { field("No."; Rec."No.") { } }
        area(FactBoxes)
        {
            part(Lines; "PF Lines") { SubPageLink = "Doc No." = field("No."); }
            part(Detail; "PF Details") { Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); }
        }
    }
}
codeunit 69977 C
{
    local procedure Seed()
    var Head: Record "PF Head"; Line: Record "PF Line"; Detail: Record "PF Detail"; Log: Codeunit "PF Log";
    begin
        Head."No." := 'H1'; Head.Insert(); Head."No." := 'H2'; Head.Insert();
        Line."Doc No." := 'H1'; Line."Line No." := 10; Line.Insert();
        Detail."Line Ref" := 10; Detail.Note := 'ten'; Detail.Insert();
        Detail."Line Ref" := 0; Detail.Note := 'wrong blank match'; Detail.Insert();
        Log.Take();
    end;
    procedure EmptyProvider(): Text
    var P: TestPage "PF Host"; Result: Text;
    begin
        Seed(); P.OpenView(); P.GoToKey('H2');
        Result := P.Detail.Note.Value;
        if P.Detail.First() then Error('Empty provider exposed a stored detail.');
        P.GoToKey('H1'); Result += '/' + P.Detail.Note.Value;
        P.Close(); exit(Result);
    end;
    procedure EmptyProviderValue(): Text
    var P: TestPage "PF Host"; Result: Text;
    begin
        Seed(); P.OpenView(); P.GoToKey('H2');
        Result := P.Lines.LineNo.Value + '/' + P.Detail.Note.Value;
        P.Close(); exit(Result);
    end;
    procedure NewHost(): Text
    var P: TestPage "PF Host"; Head: Record "PF Head"; Log: Codeunit "PF Log"; Result: Text;
    begin
        Seed(); P.OpenNew();
        Result := P.Detail.Note.Value + ':' + Log.Take();
        P."No.".SetValue('H3'); Result += ':' + Log.Take();
        P.Close();
        if not Head.Get('H3') then Error('The new host was not stored.');
        exit(Result);
    end;
}
"#;

/// `src` with the Provider-linked part a ListPart.
fn list_details(src: &str) -> String {
    let card = "PageType = CardPart";
    let fields = "layout { area(Content) { field(Note; Rec.Note) { } } }";
    assert!(src.contains(card) && src.contains(fields));
    src.replace(card, "PageType = ListPart").replace(
        fields,
        "layout { area(Content) { repeater(R) { field(Note; Rec.Note) { } } } }",
    )
}

/// `src` with the page of the Provider-linked part `Editable = false`.
fn read_only_details(src: &str) -> String {
    let at = "SourceTable = \"PF Detail\";";
    assert!(src.contains(at));
    src.replace(at, &format!("{at} Editable = false;"))
}

#[test]
fn an_empty_provider_excludes_the_blank_key_detail_of_a_read_only_part() {
    let list = list_details(SOURCE);
    assert_eq!(text(run(&read_only_details(&list), "EmptyProvider")), "/ten");
    // An editable linked part shows no row either.
    assert_eq!(text(run(&list, "EmptyProvider")), "/ten");
}

/// A CardPart linked through an empty ListPart Provider in FactBoxes of a host opened for view shows no row (state table
/// group A, `FBRWCP_z1V` `line= det=`; al-runner PR 11203 round 3, BC 28.5).
#[test]
fn an_empty_provider_with_a_cardpart_linked_part_shows_no_row() {
    assert_eq!(text(run(SOURCE, "EmptyProviderValue")), "/");
}

#[test]
fn a_new_host_with_a_factbox_provider_chain_is_refused() {
    let why = refusal(run(SOURCE, "NewHost"));
    assert!(why.contains("a new host with a Provider-chain part"), "{why}");
}

#[test]
fn an_extension_linked_listpart_does_not_match_a_blank_key_detail() {
    let src = list_details(SOURCE)
        .replace("area(FactBoxes)", "area(Content)")
        .replace(
            "trigger OnAfterGetCurrRecord() var Log: Codeunit \"PF Log\"; begin Log.Add('line=' + Format(Rec.\"Line No.\")); end;",
            "",
        )
        .replace(
            "trigger OnAfterGetCurrRecord() var Log: Codeunit \"PF Log\"; begin Log.Add('detail=' + Rec.Note); end;",
            "",
        )
        .replace(
            "part(Detail; \"PF Details\") { Provider = Lines; SubPageLink = \"Line Ref\" = field(\"Line No.\"); }",
            "",
        )
        .replace(
            "var P: TestPage \"PF Host\"; Result: Text;",
            "var P: TestPage \"PF Host\"; Result: Text; Head: Record \"PF Head\";",
        )
        .replace("P.GoToKey('H2');", "Head.Get('H2'); P.GoToRecord(Head);");
    let src = format!(
        "{src}\npageextension 69978 \"PF Host Ext\" extends \"PF Host\" {{ layout {{ addafter(Lines) {{ \
         part(Detail; \"PF Details\") {{ Provider = Lines; SubPageLink = \"Line Ref\" = field(\"Line No.\"); }} }} }} }}"
    );
    assert_eq!(text(run(&read_only_details(&src), "EmptyProvider")), "/ten");
    assert_eq!(text(run(&src, "EmptyProvider")), "/ten");
}

#[test]
fn removed_extension_parts_of_a_chain_do_not_stop_a_new_host() {
    let lines = "part(Lines; \"PF Lines\") { SubPageLink = \"Doc No.\" = field(\"No.\"); }";
    let detail = "part(Detail; \"PF Details\") { Provider = Lines; SubPageLink = \"Line Ref\" = field(\"Line No.\"); }";
    let src = SOURCE.replace(lines, "").replace(detail, "").replace(
        "Result := P.Detail.Note.Value + ':' + Log.Take();",
        "Result := Log.Take();",
    );
    let src = format!(
        "{src}\npageextension 69978 \"PF Host Ext\" extends \"PF Host\" {{ layout {{ addlast(Content) {{ \
         part(Lines; \"PF Lines\") {{ Visible = false; SubPageLink = \"Doc No.\" = field(\"No.\"); }} \
         part(Detail; \"PF Details\") {{ Visible = false; Provider = Lines; SubPageLink = \"Line Ref\" = field(\"Line No.\"); }} }} }} }}"
    );
    assert_eq!(text(run(&src, "NewHost")), ":");
}

/// A read-only CardPart as the Provider that shows no row is refused, as main refuses it: its blank record triggers are
/// not served (refusal plumbing; runner branch cardpart-provider-triggers).
#[test]
fn a_read_only_cardpart_provider_without_a_row_is_refused() {
    let list = "PageType = ListPart; SourceTable = \"PF Line\";";
    let repeater = "layout { area(Content) { repeater(R) { field(LineNo; Rec.\"Line No.\") { } } } }";
    let src = list_details(SOURCE);
    assert!(src.contains(list) && src.contains(repeater));
    let src = read_only_details(&src)
        .replace(
            list,
            "PageType = CardPart; SourceTable = \"PF Line\"; Editable = false;",
        )
        .replace(
            repeater,
            "layout { area(Content) { field(LineNo; Rec.\"Line No.\") { } } }",
        );
    let why = refusal(run(&src, "EmptyProvider"));
    assert!(
        why.contains("a part linked through a Provider part that shows no row"),
        "{why}"
    );
}

/// The same Provider added by a page extension is refused too, as main refuses it, with the linked part in
/// `area(Content)` and the Provider in either area: no probe measures it (refusal plumbing).
#[test]
fn an_extension_added_read_only_cardpart_provider_is_refused() {
    let list = "PageType = ListPart; SourceTable = \"PF Line\";";
    let repeater = "layout { area(Content) { repeater(R) { field(LineNo; Rec.\"Line No.\") { } } } }";
    let lines = "part(Lines; \"PF Lines\") { SubPageLink = \"Doc No.\" = field(\"No.\"); }";
    let detail = "part(Detail; \"PF Details\") { Provider = Lines; SubPageLink = \"Line Ref\" = field(\"Line No.\"); }";
    let src = list_details(SOURCE);
    assert!([list, repeater, lines, detail].iter().all(|t| src.contains(t)));
    let src = read_only_details(&src)
        .replace(
            list,
            "PageType = CardPart; SourceTable = \"PF Line\"; Editable = false;",
        )
        .replace(
            repeater,
            "layout { area(Content) { field(LineNo; Rec.\"Line No.\") { } } }",
        )
        .replace(lines, "")
        .replace(detail, "");
    for area in ["Content", "FactBoxes"] {
        let src = format!(
            "{src}\npageextension 69978 \"PF Host Ext\" extends \"PF Host\" {{ layout {{ \
             addlast({area}) {{ {lines} }} addlast(Content) {{ {detail} }} }} }}"
        );
        let why = refusal(run(&src, "EmptyProvider"));
        assert!(
            why.contains("a part linked through a Provider part that shows no row"),
            "{area}: {why}"
        );
    }
}
