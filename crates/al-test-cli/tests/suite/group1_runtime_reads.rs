//! Pages, reports and XmlPorts that read rows with a filter group 1 set another variable changed (al-vm
//! `pages/open/group1_open.rs`; assumption `group-one-filter-forms-other-variable`, corpus PR 2583).

use al_testkit::outcomes_alone_in;
use al_testrun::Outcome;

const SRC: &str = r#"
table 60000 "G1C Row" { fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } } keys { key(PK; Id) { } } }

page 60004 "G1C CardF"
{
    PageType = Card;
    SourceTable = "G1C Row";
    layout { area(Content) { field(Id; Rec.Id) { } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
}

codeunit 60100 "G1C Tests"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 2 do begin
            R.Id := I; R.Flag := I = 2; R.Insert();
        end;
        Commit();
    end;

    local procedure Flag()
    var R: Record "G1C Row";
    begin
        R.FilterGroup(1); R.SetRange(Flag, true); R.FilterGroup(0);
    end;

    local procedure Unflag()
    var R: Record "G1C Row";
    begin
        R.FilterGroup(1); R.SetRange(Flag); R.FilterGroup(0);
    end;

    [Test] [HandlerFunctions('H')]
    procedure BlankAfterAnotherVariableTookItBack()
    var V: Page "G1C CardF";
    begin
        Seed(); Flag(); Unflag(); V.RunModal();
    end;

    [Test] [HandlerFunctions('H')]
    procedure BlankAfterTheSameVariableTookItBack()
    var V: Page "G1C CardF"; R: Record "G1C Row";
    begin
        Seed();
        R.FilterGroup(1); R.SetRange(Flag, true); R.SetRange(Flag); R.FilterGroup(0);
        V.RunModal();
    end;

    [Test] [HandlerFunctions('H')]
    procedure StoredRowAfterAnotherVariableTookItBack()
    var V: Page "G1C CardF"; R: Record "G1C Row";
    begin
        Seed(); Flag(); Unflag(); R.Get(2); V.SetRecord(R); V.RunModal();
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "G1C CardF")
    begin
    end;
}
"#;

#[test]
fn an_on_find_record_page_opened_blank_over_another_variable_s_set_is_not_served() {
    let outcomes = outcomes_alone_in(SRC, "G1C Tests");
    for (name, outcome) in &outcomes {
        match name.as_str() {
            "BlankAfterAnotherVariableTookItBack" => assert!(
                matches!(outcome, Outcome::NotRun(why) if why.contains("A page reading its rows") && why.contains("filter group 1")),
                "{name}: {outcome:?}"
            ),
            _ => assert_eq!(outcome, &Outcome::Pass, "{name}"),
        }
    }
    assert_eq!(outcomes.len(), 3);
}

// Every expected value is a BC 28.5 cell of corpus PR 2583.
const CELLS: &str = r#"
table 60000 "G1C Row" { fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } field(3; Dec; Decimal) { } field(4; Tm; Time) { } } keys { key(PK; Id) { Clustered = true; } } }
table 60001 "G1C Blob" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { } } }

codeunit 60001 "G1C Set"
{
    SingleInstance = true;
    var Seen: Text; Calls: Integer; Holder: Record "G1C Row";

    // The one variable that wrote the set changes it again.
    procedure Hold(What: Text)
    begin
        Holder.FilterGroup(1);
        case What of
            'flag': Holder.SetRange(Flag, true);
            'dec3': begin Holder.SetRange(Flag); Holder.SetRange(Dec, 3); end;
            'time': begin Holder.SetRange(Flag); Holder.SetRange(Tm, 0T); end;
        end;
        Holder.FilterGroup(0);
    end;

    procedure Add(T: Text) begin Seen += T + ' '; end;
    procedure First(): Boolean begin Calls += 1; exit(Calls = 1); end;
    procedure Is(Expected: Text)
    begin
        if Seen <> Expected + ' ' then Error('saw "%1"', Seen);
    end;

    procedure Acts(List: Text)
    var R, Fresh : Record "G1C Row"; Part: Text;
    begin
        foreach Part in List.Split(',') do begin
            R.FilterGroup(1);
            case Part of
                'flag': R.SetRange(Flag, true);
                'unflag': R.SetRange(Flag);
                'dec35': R.SetRange(Dec, 3, 5);
                'count': if Fresh.Count() <> 2 then Error('count');
                'touch': begin Fresh.Get(1); Fresh.Modify(); end;
            end;
            R.FilterGroup(0);
        end;
    end;
}

page 60001 "G1C List"
{
    PageType = List;
    SourceTable = "G1C Row";
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } } } }
}

page 60002 "G1C Card"
{
    PageType = Card;
    SourceTable = "G1C Row";
    layout { area(Content) { field(Id; Rec.Id) { } } }
}

report 60000 "G1C Rep"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset
    {
        dataitem(Rows; "G1C Row")
        {
            trigger OnAfterGetRecord()
            var S: Codeunit "G1C Set";
            begin
                S.Add(Format(Rows.Id));
                if S.First() then begin S.Acts(InRow); S.Hold(InRow); end;
            end;
        }
    }

    var InRow: Text;
    procedure Change(List: Text) begin InRow := List; end;
}

xmlport 60000 "G1C Port"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Rows; "G1C Row")
            {
                fieldelement(Id; Rows.Id) { }
                trigger OnAfterGetRecord()
                var S: Codeunit "G1C Set";
                begin
                    S.Add(Format(Rows.Id));
                    if S.First() then S.Acts('dec35,unflag');
                end;
            }
        }
    }
}

xmlport 60001 "G1C Xml Once"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Rows; "G1C Row")
            {
                MaxOccurs = Once;
                fieldelement(Id; Rows.Id) { }
                trigger OnAfterGetRecord()
                var S: Codeunit "G1C Set";
                begin
                    S.Add('row' + Format(Rows.Id));
                    if S.First() then S.Acts(InRow);
                end;
            }
        }
    }
    trigger OnPostXmlPort()
    var S: Codeunit "G1C Set";
    begin
        S.Add('post' + Format(Rows.Id));
    end;

    var InRow: Text;
    procedure Change(List: Text) begin InRow := List; end;
}

xmlport 60002 "G1C Text Once"
{
    Direction = Export;
    UseRequestPage = false;
    Format = VariableText;
    schema
    {
        textelement(Root)
        {
            tableelement(Rows; "G1C Row")
            {
                MaxOccurs = Once;
                fieldelement(Id; Rows.Id) { }
                trigger OnAfterGetRecord()
                var S: Codeunit "G1C Set";
                begin
                    S.Add('row' + Format(Rows.Id));
                    if S.First() then S.Acts(InRow);
                end;
            }
        }
    }
    trigger OnPostXmlPort()
    var S: Codeunit "G1C Set";
    begin
        S.Add('post' + Format(Rows.Id));
    end;

    var InRow: Text;
    procedure Change(List: Text) begin InRow := List; end;
}

// The read-ahead after a Skip, and below a table element (corpus-pr2583:"REC FG1 R7 Read Ahead Tests").
table 60002 "G1C Par" { fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } } keys { key(PK; Id) { } } }

xmlport 60003 "G1C Skip Once"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Rows; "G1C Row")
            {
                MaxOccurs = Once;
                fieldelement(Id; Rows.Id) { }
                trigger OnAfterGetRecord()
                var S: Codeunit "G1C Set";
                begin
                    S.Add('row' + Format(Rows.Id));
                    if S.First() then begin S.Acts('unflag'); currXMLport.Skip(); end;
                end;
            }
        }
    }
    trigger OnPostXmlPort()
    var S: Codeunit "G1C Set";
    begin
        S.Add('post' + Format(Rows.Id));
    end;
}

xmlport 60004 "G1C Parent Once"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Par; "G1C Par")
            {
                fieldelement(P; Par.Id) { }
                tableelement(Rows; "G1C Row")
                {
                    MinOccurs = Once;
                    MaxOccurs = Once;
                    fieldelement(Id; Rows.Id) { }
                    trigger OnAfterGetRecord()
                    var S: Codeunit "G1C Set";
                    begin
                        S.Add('row' + Format(Rows.Id));
                        if S.First() then S.Acts('unflag');
                    end;
                }
                trigger OnAfterGetRecord()
                var S: Codeunit "G1C Set";
                begin
                    S.Add('par' + Format(Par.Id) + '/' + Format(Rows.Id));
                end;
            }
        }
    }
    trigger OnPostXmlPort()
    var S: Codeunit "G1C Set";
    begin
        S.Add('post' + Format(Rows.Id));
    end;
}

// corpus-pr2583:"REC FG1 R8 Held Row Tests" OneRow (cell TabLF OO X n1 p1 Back R): no next row, the record keeps its own.
xmlport 60005 "G1C Linked Once"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Par; "G1C Par")
            {
                fieldelement(P; Par.Id) { }
                tableelement(Rows; "G1C Row")
                {
                    LinkTable = Par;
                    LinkFields = Flag = field(Flag);
                    MaxOccurs = Once;
                    fieldelement(Id; Rows.Id) { }
                    trigger OnAfterGetRecord()
                    var S: Codeunit "G1C Set";
                    begin
                        S.Acts('unflag');
                    end;
                }
            }
        }
    }
    trigger OnPostXmlPort()
    var S: Codeunit "G1C Set";
    begin
        S.Add('post' + Format(Rows.Id));
    end;
}

codeunit 60100 "G1C Cells"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert();
        end;
        Commit();
    end;

    local procedure Start(Before: Text)
    var S: Codeunit "G1C Set";
    begin
        Seed();
        S.Acts(Before);
    end;

    local procedure Saw(Expected: Text)
    var S: Codeunit "G1C Set";
    begin
        S.Is(Expected);
    end;

    [Test] [HandlerFunctions('ListH')]
    procedure List_View_Live()
    var V: Page "G1C List"; R: Record "G1C Row";
    begin
        Start('flag'); V.SetTableView(R); V.RunModal(); Saw('2');
    end;

    [Test] [HandlerFunctions('ListH')]
    procedure List_View_Back()
    var V: Page "G1C List"; R: Record "G1C Row"; S: Codeunit "G1C Set";
    begin
        Start('flag'); V.SetTableView(R); S.Acts('unflag'); V.RunModal(); Saw('1');
    end;

    [Test] [HandlerFunctions('CardH')]
    procedure Card_Set3_Live()
    var V: Page "G1C Card"; R: Record "G1C Row";
    begin
        Start('flag'); R.Get(3); V.SetRecord(R); V.RunModal(); Saw('4');
    end;

    [Test] [HandlerFunctions('ListH')]
    procedure List_Run3_Live()
    var R: Record "G1C Row";
    begin
        Start('flag'); R.Get(3); Page.RunModal(Page::"G1C List", R); Saw('4');
    end;

    [Test] [HandlerFunctions('WalkH')]
    procedure PgRun_A_Live_None_Back()
    var R: Record "G1C Row";
    begin
        Start('flag'); Page.Run(Page::"G1C List", R); Saw('2 4 0');
    end;

    [Test]
    procedure Rep_F_BtoD35()
    var V: Report "G1C Rep";
    begin
        Start('flag'); V.Change('dec35,unflag'); V.Run(); Saw('2 3 4 5');
    end;

    [Test]
    procedure Rep_OwnSetToDec3()
    var V: Report "G1C Rep"; S: Codeunit "G1C Set";
    begin
        Seed(); S.Hold('flag'); V.Change('dec3'); V.Run(); Saw('2 3');
    end;

    [Test]
    procedure Rep_OwnSetToTime()
    var V: Report "G1C Rep"; S: Codeunit "G1C Set";
    begin
        Seed(); S.Hold('flag'); V.Change('time'); V.Run();
    end;

    // corpus-pr2583:"REC FG1 R7 Page View Tests", cells C_Sort_B_Run0_Live and C_Sort_D_None_Live.
    [Test] [HandlerFunctions('CardH')]
    procedure Card_BlankRecordStatement()
    var R: Record "G1C Row";
    begin
        Start('flag'); Page.RunModal(Page::"G1C Card", R); Saw('2');
    end;

    [Test] [HandlerFunctions('CardH')]
    procedure Card_DecimalSet()
    var V: Page "G1C Card";
    begin
        Start('dec35'); V.RunModal(); Saw('3');
    end;

    [Test]
    procedure Port_F_BtoD35()
    var V: XmlPort "G1C Port"; Blob: Record "G1C Blob" temporary; Os: OutStream;
    begin
        Start('flag'); Blob.Data.CreateOutStream(Os); V.SetDestination(Os); V.Export(); Saw('2 3 4 5');
    end;

    // Round 17: the trigger changes the set and writes the table.
    [Test]
    procedure Text_ChangeAndModify()
    var V: XmlPort "G1C Text Once"; Blob: Record "G1C Blob" temporary; Os: OutStream;
    begin
        Start('flag'); Blob.Data.CreateOutStream(Os); V.Change('unflag,touch'); V.SetDestination(Os); V.Export();
    end;

    // The first set of the table comes in the pass: the rows stay those without it.
    [Test]
    procedure Xml_FirstSet()
    var V: XmlPort "G1C Port"; Blob: Record "G1C Blob" temporary; Os: OutStream;
    begin
        Seed(); Blob.Data.CreateOutStream(Os); V.SetDestination(Os); V.Export(); Saw('1 2 3 4 5');
    end;

    // The same, after a call that runs through the assumption alone.
    [Test]
    procedure Xml_FirstSet_AfterRefusedCall()
    var V: XmlPort "G1C Port"; Blob: Record "G1C Blob" temporary; Os: OutStream;
    begin
        Start('flag,count,unflag'); Blob.Data.CreateOutStream(Os); V.SetDestination(Os); V.Export();
    end;

    // The record keeps no filter of the first export's set: the second, over a form without a cell, reads every row.
    [Test]
    procedure Text_AgainOverUnmeasuredSet()
    var V: XmlPort "G1C Text Once"; S: Codeunit "G1C Set"; Blob: Record "G1C Blob" temporary; Os: OutStream;
    begin
        Seed(); S.Hold('flag'); Blob.Data.CreateOutStream(Os); V.SetDestination(Os); V.Export();
        S.Hold('time'); V.Export(); Saw('row2 post4 row1 post2');
    end;

    [Test]
    procedure Xml_Once_F_Back()
    var V: XmlPort "G1C Xml Once"; Blob: Record "G1C Blob" temporary; Os: OutStream; Is: InStream; Line, All: Text;
    begin
        Start('flag'); Blob.Data.CreateOutStream(Os); V.Change('unflag'); V.SetDestination(Os); V.Export();
        Saw('row2 post3');
        Blob.Data.CreateInStream(Is);
        while not Is.EOS() do begin Is.ReadText(Line); All += Line; end;
        if StrPos(All, '>2<') = 0 then Error('out %1', All);
    end;

    [Test]
    procedure Text_Once_F_Back()
    var V: XmlPort "G1C Text Once"; Blob: Record "G1C Blob" temporary; Os: OutStream; Is: InStream; Line: Text;
    begin
        Start('flag'); Blob.Data.CreateOutStream(Os); V.Change('unflag'); V.SetDestination(Os); V.Export();
        Saw('row2 post3');
        Blob.Data.CreateInStream(Is);
        Is.ReadText(Line);
        if Line <> '"2"' then Error('out %1', Line);
    end;

    local procedure Rows3()
    var R: Record "G1C Row";
    begin
        Start('flag'); R.SetFilter(Id, '>3'); R.DeleteAll();
    end;

    [Test]
    procedure Xml_Once_Skip_Back()
    var V: XmlPort "G1C Skip Once"; Blob: Record "G1C Blob" temporary; Os: OutStream;
    begin
        Rows3(); Blob.Data.CreateOutStream(Os); V.SetDestination(Os); V.Export(); Saw('row2 post3');
    end;

    [Test]
    procedure Xml_TableParent_Once_Back()
    var V: XmlPort "G1C Parent Once"; P: Record "G1C Par"; Blob: Record "G1C Blob" temporary; Os: OutStream; I: Integer;
    begin
        Rows3();
        for I := 1 to 2 do begin P.Id := I; P.Insert(); end;
        Blob.Data.CreateOutStream(Os); V.SetDestination(Os); V.Export(); Saw('par1/0 row2 par2/3 row1 post2');
    end;

    [Test]
    procedure Xml_Linked_Once_Changed()
    var V: XmlPort "G1C Linked Once"; P: Record "G1C Par"; Blob: Record "G1C Blob" temporary; Os: OutStream;
    begin
        Rows3(); P.Id := 1; P.Flag := true; P.Insert();
        Blob.Data.CreateOutStream(Os); V.SetDestination(Os); V.Export(); Saw('post2');
    end;

    [ModalPageHandler]
    procedure ListH(var P: TestPage "G1C List")
    var S: Codeunit "G1C Set";
    begin
        S.Add(Format(P.Id.AsInteger()));
    end;

    [ModalPageHandler]
    procedure CardH(var P: TestPage "G1C Card")
    var S: Codeunit "G1C Set";
    begin
        S.Add(Format(P.Id.AsInteger()));
    end;

    [PageHandler]
    procedure WalkH(var P: TestPage "G1C List")
    var S: Codeunit "G1C Set"; Rounds: Integer;
    begin
        if P.First() then
            repeat
                Rounds += 1;
                S.Add(Format(P.Id.AsInteger()));
            until not P.Next() or (Rounds > 9);
    end;
}
"#;

#[test]
fn pages_reports_and_xml_ports_give_the_measured_cells_over_another_variable_s_set() {
    let outcomes = outcomes_alone_in(CELLS, "G1C Cells");
    let wrong: Vec<_> = outcomes
        .iter()
        .filter(|(name, outcome)| match name.as_str() {
            // A form without a cell, over filters an earlier read took from the set: not read.
            "Rep_OwnSetToTime"
            // The set changes while an XmlPort pass that read its rows from it runs.
            | "Port_F_BtoD35"
            | "Xml_Once_F_Back"
            | "Text_Once_F_Back"
            | "Xml_Once_Skip_Back"
            | "Xml_TableParent_Once_Back"
            | "Xml_Linked_Once_Changed"
            | "Text_ChangeAndModify"
            | "Xml_FirstSet_AfterRefusedCall" => !matches!(outcome, Outcome::NotRun(why) if why.contains("filter group 1")),
            _ => *outcome != Outcome::Pass,
        })
        .collect();
    assert!(wrong.is_empty(), "{wrong:#?}");
    assert_eq!(outcomes.len(), 20);
}
