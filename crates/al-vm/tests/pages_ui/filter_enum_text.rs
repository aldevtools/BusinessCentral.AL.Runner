//! `TestPage.Filter.SetFilter` on an Enum field of a page the test opened with OpenEdit: what GetFilter reads after a value replaces
//! a filter, where a Worksheet with its own OnFindRecord lands, and which extension of the page keeps the refusal of an `=` text
//! (`filter_reading.rs`, `find_worksheet_lands_at_start`, `extended_reads_measured`). The values are those of the cells each test names.

use al_builtins::assumptions::{Assumption, clear_hits, take_hits};
use al_builtins::value::Value;

const SRC: &str = r#"
enum 69960 "ET Kind"
{
    value(0; " ") { Caption = ' '; }
    value(1; Open) { Caption = 'Open'; }
    value(2; Released) { Caption = 'Released'; }
}
enum 69961 "ET Plain" { value(0; None) { } value(1; Open) { } value(2; Released) { } }
table 69960 "ET Row"
{
    fields { field(1; Id; Integer) { } field(2; Kind; Enum "ET Kind") { } field(3; Other; Enum "ET Kind") { } field(4; Flag; Boolean) { } field(5; Plain; Enum "ET Plain") { } field(6; Plain2; Enum "ET Plain") { } }
    keys { key(PK; Id) { } }
    procedure Fill()
    begin
        for Id := 1 to 5 do begin Kind := "ET Kind".FromInteger(Id mod 3); Insert(); end;
        FindFirst();
    end;
}
codeunit 69960 "ET Log"
{
    SingleInstance = true;
    var Asked: Text;
    procedure Add(Which: Text) begin Asked += Which + ';'; end;
    procedure Take() R: Text begin R := Asked; Asked := ''; end;
}
page 69960 "ET List"
{
    PageType = List; SourceTable = "ET Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Kind; Rec.Kind) { } field(Other; Rec.Other) { } field(Flag; Rec.Flag) { } field(Plain; Rec.Plain) { } field(Plain2; Rec.Plain2) { } } } }
}
page 69961 "ET Worksheet"
{
    PageType = Worksheet; SourceTable = "ET Row"; SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Kind; Rec.Kind) { } field(Other; Rec.Other) { } field(Flag; Rec.Flag) { } } } }
    trigger OnOpenPage() begin Rec.Fill(); end;
}
page 69962 "ET Card"
{
    PageType = Card; SourceTable = "ET Row";
    layout { area(Content) { field(Id; Rec.Id) { } field(Kind; Rec.Kind) { } } }
}
page 69963 "ET Find Worksheet"
{
    PageType = Worksheet; SourceTable = "ET Row"; SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Kind; Rec.Kind) { } } } }
    trigger OnOpenPage() begin Rec.Fill(); end;
    trigger OnFindRecord(Which: Text): Boolean var Log: Codeunit "ET Log"; begin Log.Add(Which); exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
}
page 69964 "ET Open Ext"
{
    PageType = Worksheet; SourceTable = "ET Row"; SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Kind; Rec.Kind) { } } } }
    trigger OnOpenPage() begin Rec.Fill(); end;
}
pageextension 69964 "ET Open Ext X" extends "ET Open Ext" { trigger OnOpenPage() begin end; }
page 69965 "ET Read Ext"
{
    PageType = Worksheet; SourceTable = "ET Row"; SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Kind; Rec.Kind) { } } } }
    trigger OnOpenPage() begin Rec.Fill(); end;
}
pageextension 69965 "ET Read Ext X" extends "ET Read Ext" { trigger OnAfterGetRecord() begin end; }
page 69966 "ET Own Filter"
{
    PageType = Worksheet; SourceTable = "ET Row"; SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Kind; Rec.Kind) { } } } }
    trigger OnOpenPage() begin Rec.Fill(); Rec.SetFilter(Kind, '<>%1|%2', Rec.Kind::Open, Rec.Kind::Released); end;
}
codeunit 69961 C
{
    procedure OnList(Texts: Text) R: Text
    var P: TestPage "ET List"; T: Text;
    begin
        P.OpenEdit();
        foreach T in Texts.Split(';') do begin P.Filter.SetFilter(Kind, T); R += P.Filter.GetFilter(Kind) + ';'; end;
    end;

    procedure OnWorksheet(Texts: Text) R: Text
    var P: TestPage "ET Worksheet"; T: Text;
    begin
        P.OpenEdit();
        foreach T in Texts.Split(';') do begin P.Filter.SetFilter(Kind, T); R += P.Filter.GetFilter(Kind) + ';'; end;
    end;

    procedure OnCard(Texts: Text) R: Text
    var P: TestPage "ET Card"; T: Text;
    begin
        P.OpenEdit();
        foreach T in Texts.Split(';') do begin P.Filter.SetFilter(Kind, T); R += P.Filter.GetFilter(Kind) + ';'; end;
    end;

    procedure OtherField(): Text
    var P: TestPage "ET Worksheet";
    begin
        P.OpenEdit();
        P.Filter.SetFilter(Kind, '<>Open');
        P.Filter.SetFilter(Other, 'Open');
        exit(P.Filter.GetFilter(Kind) + ';' + P.Filter.GetFilter(Other));
    end;

    procedure BooleanBeside(): Text
    var P: TestPage "ET Worksheet";
    begin
        P.OpenEdit();
        P.Filter.SetFilter(Flag, 'No');
        P.Filter.SetFilter(Kind, '<>Open');
        P.Filter.SetFilter(Kind, 'Open');
        P.Filter.SetFilter(Flag, 'Yes');
        exit(P.Filter.GetFilter(Kind) + ';' + P.Filter.GetFilter(Flag));
    end;

    procedure AfterAnUnmeasuredStep(): Text
    var P: TestPage "ET List";
    begin
        P.OpenEdit();
        P.Filter.SetFilter(Plain, 'Open');
        P.Filter.SetFilter(Plain2, 'Open..Released');
        P.Filter.SetFilter(Plain, 'Released');
        exit(P.Filter.GetFilter(Plain));
    end;

    procedure Landing(Down: Text; T: Text) R: Text
    var P: TestPage "ET Find Worksheet"; Log: Codeunit "ET Log";
    begin
        P.OpenEdit();
        P.First();
        if Down = 'down' then begin P.Next(); P.Next(); end;
        Log.Take();
        P.Filter.SetFilter(Kind, T);
        R := Log.Take();
        exit(R + P.Id.Value());
    end;

    procedure OpenExt(): Text
    var P: TestPage "ET Open Ext";
    begin
        P.OpenEdit();
        P.Filter.SetFilter(Kind, '=Open');
        exit('[' + P.Filter.GetFilter(Kind) + ']' + P.Id.Value());
    end;

    procedure OwnFilter(): Text
    var P: TestPage "ET Own Filter";
    begin
        P.OpenEdit();
        exit(P.Filter.GetFilter(Kind));
    end;

    procedure ReadExt(): Text
    var P: TestPage "ET Read Ext";
    begin
        P.OpenEdit();
        P.Filter.SetFilter(Kind, '=Open');
        exit('[' + P.Filter.GetFilter(Kind) + ']' + P.Id.Value());
    end;
}
"#;

fn call(proc: &str, args: &[&str]) -> Result<Value, al_builtins::native::Signal> {
    let args = args.iter().map(|a| Value::Text((*a).into())).collect();
    al_testkit::run_with(SRC, "C", proc, args).map(|(v, _)| v)
}

fn text(proc: &str, args: &[&str]) -> String {
    al_testkit::text(call(proc, args))
}

// corpus PR 2713, EnumBlankCaptionNeighbors.al, `G5_LD` and `G5_WT`: a value that replaces a filter of its field reads as its number,
// a list keeps its captions, a dropped `=` text changes nothing.
#[test]
fn a_value_that_replaces_a_filter_on_its_enum_field_reads_as_its_number() {
    for page in ["OnList", "OnWorksheet"] {
        for (texts, read) in [
            ("Open", "Open;"),
            ("<>Open;Open", "<>1;1;"),
            ("=Open;<>Open;Open", ";<>1;1;"),
            ("<>Open;=Open;Released", "<>1;<>1;2;"),
            ("=Open;Open", ";Open;"),
            ("<>Open;Released|Open", "<>1;Released|Open;"),
        ] {
            assert_eq!(text(page, &[texts]), read, "{page} {texts}");
        }
    }
}

// corpus PR 2713 `G3_cross_nowalk`: the first filter of another Enum field reads as its caption. A Boolean field next to it and an
// Enum field with captions on a Card are not measured: main's text stays. An Enum field without captions of a List has main's own reading: a
// step no cell measures ends it until the page closes, and an Enum filter does not start another one.
#[test]
fn only_the_enum_field_of_the_replaced_filter_reads_as_a_number() {
    assert_eq!(text("OtherField", &[]), "<>1;Open");
    assert_eq!(text("BooleanBeside", &[]), "1;Yes");
    assert_eq!(text("OnCard", &["<>Open;Open"]), "<>1;Open;");
    assert_eq!(text("AfterAnUnmeasuredStep", &[]), "Released");
}

// A list with a `<>` part that a Card holds, or that page code set, is no cell of corpus PR 2713 `G4_*`: main's captions stay.
#[test]
fn a_list_with_a_ne_part_keeps_its_captions_off_the_measured_pages() {
    clear_hits();
    assert_eq!(text("OnCard", &["<>Open|Released"]), "<>Open|Released;");
    assert_eq!(text("OnCard", &["<>Open|<>Released"]), "<>Open|<>Released;");
    assert_eq!(text("OwnFilter", &[]), "<>Open|Released");
    assert!(!take_hits().contains(&Assumption::TestfilterEnumTextAtoms));
}

// corpus PR 2713 `NeList_*`. BC reads `Released|<>Open` as `Released` (`NeSecond_*`); that is not served, main's text stays.
#[test]
fn a_list_that_starts_with_a_ne_part_reads_as_numbers_on_the_measured_pages() {
    for page in ["OnList", "OnWorksheet"] {
        assert_eq!(text(page, &["<>Open|=Released"]), "<>1|2;", "{page}");
        assert_eq!(text(page, &["<>Open|Released"]), "<>1|2;", "{page}");
        assert_eq!(text(page, &["<>Open|<>Released"]), "<>1|<>2;", "{page}");
        assert_eq!(text(page, &["Released|<>Open"]), "Released|<>Open;", "{page}");
    }
}

#[test]
fn only_a_read_that_differs_from_the_caption_rests_on_the_assumption() {
    for (texts, marked) in [("Open", false), ("<>Open;Open", true), ("Open;<>Open", false)] {
        clear_hits();
        text("OnList", &[texts]);
        assert_eq!(
            take_hits().contains(&Assumption::TestFilterTestSetFilterReread),
            marked,
            "{texts}"
        );
    }
}

// corpus PR 2827 "WLE Tests": the Worksheet asks its OnFindRecord for `-` after a filter, also from a row further down.
#[test]
fn a_temporary_worksheet_with_its_own_find_lands_at_the_start_after_a_filter() {
    for from in ["first", "down"] {
        assert_eq!(text("Landing", &[from, "Released"]), "-;2", "{from}");
        assert_eq!(text("Landing", &[from, "=Released"]), "-;1", "{from}");
    }
}

// corpus PR 2822: `CtlExt_*` (an extension with OnOpenPage only) sets no filter; `TrigExt_*` (OnAfterGetRecord) keeps the refusal.
#[test]
fn an_extension_with_a_row_trigger_keeps_the_refusal_of_an_eq_text() {
    assert_eq!(text("OpenExt", &[]), "[]1");
    let why = al_testkit::refusal(call("ReadExt", &[]));
    assert!(
        why.contains("the text '=Open' on a Worksheet page") && why.contains("opened with OpenEdit"),
        "{why}"
    );
}
