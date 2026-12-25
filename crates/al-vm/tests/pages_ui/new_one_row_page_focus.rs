//! A TestPage New() on a page that shows one row (pages/new_row_focus.rs): the focused control stands in the new row, so a
//! SetValue on another control outside the key inserts the row with that field still blank, and Close saves the value. A List
//! keeps the focus on the old row and inserts only at Close. Corpus PR 2241 (testpage/new-setvalue-insert, codeunit
//! "NSI Tests", not pinned yet; assumption new-row-focus-stays-in-row) measures both on BC 27.5, 28.5 and 29.0.

const SRC: &str = r#"
codeunit 52827 "NRF Log"
{
    SingleInstance = true;
    var Entries: Text;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit(R); end;
}
table 52822 "NRF Host"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } field(3; Code2; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() var Log: Codeunit "NRF Log"; begin Log.Add('H.OnInsert:' + Show()); end;
    trigger OnModify() var Log: Codeunit "NRF Log"; begin Log.Add('H.OnModify:' + Show()); end;
    trigger OnRename() var Log: Codeunit "NRF Log"; begin Log.Add('H.OnRename:' + xRec."No." + '>' + "No."); end;
    procedure Show(): Text begin exit("No." + '/' + Name + '/' + Code2); end;
}
table 52828 "NRF Writing Host"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } field(3; Code2; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() var Log: Codeunit "NRF Log"; begin Log.Add('W.OnInsert:' + Show()); Code2 := 'INS'; end;
    trigger OnModify() var Log: Codeunit "NRF Log"; begin Log.Add('W.OnModify:' + Show()); end;
    trigger OnRename() var Log: Codeunit "NRF Log"; begin Log.Add('W.OnRename:' + xRec."No." + '>' + "No."); end;
    procedure Show(): Text begin exit("No." + '/' + Name + '/' + Code2); end;
}
table 52829 "NRF Line"
{
    fields { field(1; "Doc No."; Code[20]) { } field(2; "Line No."; Integer) { } field(3; Note; Text[30]) { } }
    keys { key(PK; "Doc No.", "Line No.") { Clustered = true; } }
}
page 52830 "NRF Traced Lines"
{
    PageType = ListPart;
    SourceTable = "NRF Line";
    layout { area(Content) { repeater(R) { field("Line No."; Rec."Line No.") { } field(Note; Rec.Note) { } } } }
    trigger OnOpenPage() var Log: Codeunit "NRF Log"; begin Log.Add('P.OnOpenPage'); end;
}
page 52823 "NRF Card" { PageType = Card; SourceTable = "NRF Host";
    layout { area(Content) { group(G) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } field(Code2; Rec.Code2) { } } } } }
page 52826 "NRF Card Name First" { PageType = Card; SourceTable = "NRF Host";
    layout { area(Content) { group(G) { field(Name; Rec.Name) { } field("No."; Rec."No.") { } field(Code2; Rec.Code2) { } } } } }
page 52831 "NRF Writing Card" { PageType = Card; SourceTable = "NRF Writing Host";
    layout { area(Content) { group(G) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } field(Code2; Rec.Code2) { } } } } }
page 52832 "NRF Card Traced Part" { PageType = Card; SourceTable = "NRF Host";
    layout { area(Content) { group(G) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } field(Code2; Rec.Code2) { } }
        part(Lines; "NRF Traced Lines") { SubPageLink = "Doc No." = field("No."); } } } }
page 52824 "NRF List" { PageType = List; SourceTable = "NRF Host";
    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } field(Code2; Rec.Code2) { } } } } }
table 52833 "NRF Typed Host"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } field(3; Code2; Decimal) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() var Log: Codeunit "NRF Log"; begin Log.Add('D.OnInsert:' + Show()); end;
    trigger OnModify() var Log: Codeunit "NRF Log"; begin Log.Add('D.OnModify:' + Show()); end;
    trigger OnRename() var Log: Codeunit "NRF Log"; begin Log.Add('D.OnRename:' + xRec."No." + '>' + "No."); end;
    procedure Show(): Text begin exit("No." + '/' + Name); end;
}
page 52834 "NRF Typed Card" { PageType = Card; SourceTable = "NRF Typed Host";
    layout { area(Content) { group(G) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } field(Code2; Rec.Code2) { } } } } }
page 52835 "NRF Lines"
{
    PageType = ListPart;
    SourceTable = "NRF Line";
    layout { area(Content) { repeater(R) { field("Line No."; Rec."Line No.") { } field(Note; Rec.Note) { } } } }
}
page 52836 "NRF Card Lines" { PageType = Card; SourceTable = "NRF Host";
    layout { area(Content) { group(G) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } field(Code2; Rec.Code2) { } }
        part(Lines; "NRF Lines") { SubPageLink = "Doc No." = field("No."); } } } }
page 52837 "NRF ListPlus Linked" { PageType = ListPlus; SourceTable = "NRF Host";
    layout { area(Content) { group(G) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } field(Code2; Rec.Code2) { } }
        part(Lines; "NRF Lines") { SubPageLink = "Doc No." = field("No."); } } } }
page 52838 "NRF Card Unlinked" { PageType = Card; SourceTable = "NRF Host";
    layout { area(Content) { group(G) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } field(Code2; Rec.Code2) { } }
        part(Lines; "NRF Lines") { } } } }
table 52840 "NRF Qty Host"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } field(3; Qty; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() var Log: Codeunit "NRF Log"; begin Log.Add('H.OnInsert:' + Show()); end;
    trigger OnModify() var Log: Codeunit "NRF Log"; begin Log.Add('H.OnModify:' + Show()); end;
    trigger OnRename() var Log: Codeunit "NRF Log"; begin Log.Add('H.OnRename:' + xRec."No." + '>' + "No."); end;
    procedure Show(): Text begin exit("No." + '/' + Name + '/' + Format(Qty)); end;
}
page 52840 "NRF Qty Card Lines" { PageType = Card; SourceTable = "NRF Qty Host";
    layout { area(Content) { group(G) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } field(Qty; Rec.Qty) { } }
        part(Lines; "NRF Lines") { SubPageLink = "Doc No." = field("No."); } } } }
page 52841 "NRF Card Two Parts" { PageType = Card; SourceTable = "NRF Host";
    layout { area(Content) { group(G) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } field(Code2; Rec.Code2) { } }
        part(Lines; "NRF Lines") { SubPageLink = "Doc No." = field("No."); }
        part(Free; "NRF Lines") { } } } }
page 52839 "NRF Card FactBox Linked" { PageType = Card; SourceTable = "NRF Host";
    layout { area(Content) { group(G) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } field(Code2; Rec.Code2) { } } }
        area(FactBoxes) { part(Lines; "NRF Lines") { SubPageLink = "Doc No." = field("No."); } } } }
codeunit 52825 C
{
    procedure LogEnabledPartValue(): Text
    var P: TestPage "NRF Card Lines"; Log: Codeunit "NRF Log"; R: Text;
    begin
        P.OpenNew(); P.New(); P.Name.SetValue('N1');
        P.Code2.Enabled();
        R := Log.Take() + ' call ' + P.Lines.Note.Value() + Log.Take();
        P.Close();
        exit(R + ' close ' + Log.Take());
    end;
    procedure LogCodeRestoredPartValue(): Text
    var P: TestPage "NRF Card Lines"; Log: Codeunit "NRF Log"; R: Text;
    begin
        P.OpenNew(); P.New(); P.Code2.SetValue('C1'); P.Code2.SetValue(' ');
        R := Log.Take() + ' call ' + P.Lines.Note.Value() + Log.Take();
        P.Close();
        exit(R + ' close ' + Log.Take());
    end;
    procedure LogSecondFieldRestoredPartValue(): Text
    var P: TestPage "NRF Card Lines"; Log: Codeunit "NRF Log"; R: Text;
    begin
        P.OpenNew(); P.New(); P.Code2.SetValue('C1'); P.Name.SetValue('N1'); P.Code2.SetValue(' ');
        R := Log.Take() + ' call ' + P.Lines.Note.Value() + Log.Take();
        P.Close();
        exit(R + ' close ' + Log.Take());
    end;
    procedure LogZeroRestoredPartValue(): Text
    var P: TestPage "NRF Qty Card Lines"; Log: Codeunit "NRF Log"; R: Text;
    begin
        P.OpenNew(); P.New(); P.Qty.SetValue(5); P.Qty.SetValue(0);
        R := Log.Take() + ' call ' + P.Lines.Note.Value() + Log.Take();
        P.Close();
        exit(R + ' close ' + Log.Take());
    end;
    procedure LogAsIntegerThenValue(): Text
    var P: TestPage "NRF Card Unlinked"; Line: Record "NRF Line"; Log: Codeunit "NRF Log"; R: Text;
    begin
        Line."Doc No." := 'H1'; Line."Line No." := 10; Line.Note := 'a'; Line.Insert();
        P.OpenNew(); P.New(); P.Name.SetValue('N1');
        R := Log.Take() + ' integer ' + Format(P.Lines."Line No.".AsInteger()) + Log.Take();
        R += ' call ' + P.Lines.Note.Value() + Log.Take();
        P.Close();
        exit(R + ' close ' + Log.Take());
    end;
    procedure TwoPartsSecondFieldRestored(): Text
    var P: TestPage "NRF Card Two Parts";
    begin
        P.OpenNew(); P.New(); P.Code2.SetValue('C1'); P.Name.SetValue('N1'); P.Code2.SetValue(' ');
        exit(P.Lines.Note.Value());
    end;
    procedure PartReadAfterActivate(): Text
    var P: TestPage "NRF Card Lines"; H: Record "NRF Host"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Code2.Activate();
        s := P.Lines.Note.Value();
        H.FindFirst();
        exit(H.Name);
    end;
    procedure PartReadAfterActivateAndType(): Text
    var P: TestPage "NRF Card Lines"; H: Record "NRF Host"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Code2.Activate();
        P.Code2.SetValue('C1');
        s := P.Lines.Note.Value();
        H.FindFirst();
        exit(H.Name);
    end;
    procedure PartReadAfterActivateAndRetype(): Text
    var P: TestPage "NRF Card Lines"; H: Record "NRF Host"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Code2.Activate();
        P.Name.SetValue('N2');
        s := P.Lines.Note.Value();
        H.FindFirst();
        exit(H.Name);
    end;
    procedure PartReadAfterEditable(): Text
    var P: TestPage "NRF Card Lines"; H: Record "NRF Host"; s: Text; b: Boolean;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        b := P.Editable();
        s := P.Lines.Note.Value();
        H.FindFirst();
        exit(H.Name);
    end;
    procedure PartReadAfterEnabled(): Text
    var P: TestPage "NRF Card Lines"; b: Boolean;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        b := P.Code2.Enabled();
        exit(P.Lines.Note.Value());
    end;
    procedure PartReadAfterBlankName(): Text
    var P: TestPage "NRF Card Lines"; H: Record "NRF Host"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Name.SetValue('');
        s := P.Lines.Note.Value();
        H.FindFirst();
        exit('<' + H.Name + '>');
    end;
    procedure WriteAfterTooLongName()
    var P: TestPage "NRF Card Lines";
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Name.SetValue(PadStr('', 200, 'x'));
        P.Code2.SetValue('C1');
    end;
    procedure WriteAfterPageCallAfterTooLongName()
    var P: TestPage "NRF Card Lines"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Name.SetValue(PadStr('', 200, 'x'));
        s := P.Caption();
        P.Code2.SetValue('C1');
    end;
    procedure TooLongPartNoteAfterTyped()
    var P: TestPage "NRF Card Lines";
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Lines.Note.SetValue(PadStr('', 31, 'x'));
    end;
    procedure PartNoteAssignedAfterTyped()
    var P: TestPage "NRF Card Lines";
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Lines.Note.Value := 'x';
    end;
    procedure PartNoteAfterSecondField()
    var P: TestPage "NRF Card Lines";
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Code2.SetValue('C1');
        P.Lines.Note.SetValue('x');
    end;
    procedure PartReadAfterCodeAssignedBlank()
    var P: TestPage "NRF Card Lines"; t: Text;
    begin
        P.OpenNew();
        P.New();
        P.Code2.SetValue('C1');
        P.Code2.Value := '';
        t := P.Lines.Note.Value();
    end;
    procedure PartNoteAfterServedPartRead()
    var P: TestPage "NRF Card Lines"; t: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        t := P.Lines.Note.Value();
        P.Lines.Note.SetValue('x');
    end;
    procedure SecondPartReadAfterSortAndWrite()
    var P: TestPage "NRF Card Lines"; t: Text; b: Boolean;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        t := P.Lines.Note.Value();
        b := P.Filter.Ascending(false);
        P.Name.SetValue('N2');
        t := P.Lines.Note.Value();
    end;
    procedure PartReadAfterSecondFieldAndRestore()
    var P: TestPage "NRF Card Lines"; t: Text;
    begin
        P.OpenNew();
        P.New();
        P.Code2.SetValue('C1');
        P.Name.SetValue('N1');
        P.Code2.SetValue(' ');
        t := P.Lines.Note.Value();
    end;
    procedure PartTypedGetterAfterEnabled(): Integer
    var P: TestPage "NRF Card Lines"; b: Boolean;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        b := P.Code2.Enabled();
        exit(P.Lines."Line No.".AsInteger());
    end;
    procedure PartReadAfterCodeBlankedAgain(): Text
    var P: TestPage "NRF Card Lines";
    begin
        P.OpenNew();
        P.New();
        P.Code2.SetValue('C1');
        P.Code2.SetValue('');
        exit(P.Lines.Note.Value());
    end;
    procedure PartReadAfterTooLongName(): Text
    var P: TestPage "NRF Card Lines"; H: Record "NRF Host"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Name.SetValue(PadStr('', 200, 'x'));
        s := P.Lines.Note.Value();
        H.FindFirst();
        exit('<' + H.Name + '>');
    end;
    procedure UnlinkedPartReadAfterCaption(): Text
    var P: TestPage "NRF Card Unlinked"; H: Record "NRF Host"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        s := P.Caption();
        s := P.Lines.Note.Value();
        H.FindFirst();
        exit(H.Name);
    end;
    procedure FactBoxLinkedPartInsert(): Text
    var P: TestPage "NRF Card FactBox Linked"; H: Record "NRF Host";
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        exit(Format(H.Count()));
    end;
    procedure PartReadAfterHostAssert(): Text
    var P: TestPage "NRF Card Lines"; H: Record "NRF Host"; s: Text; n: Integer;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Name.AssertEquals('N1');
        n := P.ValidationErrorCount();
        s := P.Lines.Note.Value();
        H.FindFirst();
        exit(H.Name);
    end;
    procedure PartReadAfterSameControlTypedAgain(): Text
    var P: TestPage "NRF Card Lines"; H: Record "NRF Host"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Name.SetValue('N2');
        s := P.Lines.Note.Value();
        H.FindFirst();
        exit(H.Name);
    end;
    procedure PartReadAfterFilterRead(): Text
    var P: TestPage "NRF Card Lines"; H: Record "NRF Host"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        s := P.Filter.GetFilter("No.");
        s := P.Lines.Note.Value();
        H.FindFirst();
        exit(H.Name);
    end;
    procedure PartReadAfterSecondTyped(): Text
    var P: TestPage "NRF Card Lines"; H: Record "NRF Host"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        P.Code2.SetValue('C1');
        s := P.Lines.Note.Value();
        H.FindFirst();
        exit(H.Name);
    end;
    procedure Rows(): Text
    var H: Record "NRF Host"; R: Text;
    begin
        if H.FindSet() then repeat R += '[' + H."No." + '|' + H.Name + '|' + H.Code2 + ']'; until H.Next() = 0;
        exit(Format(H.Count()) + R);
    end;
    procedure CardNew(): Text
    var P: TestPage "NRF Card"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        s := Rows();
        P.Close();
        exit(s + ' ' + Rows());
    end;
    procedure CardSameControlBeforeNew(): Text
    var P: TestPage "NRF Card"; H: Record "NRF Host"; s: Text;
    begin
        H."No." := 'H1';
        H.Insert();
        P.OpenEdit();
        P.Name.SetValue('E');
        P.New();
        P.Name.SetValue('N1');
        s := Rows();
        P.Close();
        exit(s + ' ' + Rows());
    end;
    procedure CardNameFirst(): Text
    var P: TestPage "NRF Card Name First"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Code2.SetValue('C1');
        s := Rows();
        P.Close();
        exit(s + ' ' + Rows());
    end;
    procedure ListNew(): Text
    var P: TestPage "NRF List"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        s := Rows();
        P.Close();
        exit(s + ' ' + Rows());
    end;
    procedure WritingCardNew(): Text
    var P: TestPage "NRF Writing Card"; W: Record "NRF Writing Host"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        s := Format(W.Count());
        P.Close();
        if W.FindFirst() then
            exit(s + ' ' + Format(W.Count()) + '[' + W."No." + '|' + W.Name + '|' + W.Code2 + ']');
        exit(s + ' 0');
    end;
    procedure TracedPartCardNew(): Text
    var P: TestPage "NRF Card Traced Part"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        s := Rows();
        P.Close();
        exit(s + ' ' + Rows());
    end;
    procedure Store(No: Code[20])
    var H: Record "NRF Host";
    begin
        H."No." := No;
        H.Insert();
    end;
    procedure Typed(var P: TestPage "NRF Card"): Text
    var H: Record "NRF Host"; s: Text;
    begin
        P.New();
        P.Name.SetValue('N1');
        s := Format(H.Count());
        P.Close();
        exit(s + ' ' + Format(H.Count()));
    end;
    procedure EditThenMove(): Text
    var P: TestPage "NRF Card";
    begin
        Store('H1');
        Store('H2');
        P.OpenEdit();
        P.Code2.SetValue('E');
        P.Next();
        exit(Typed(P));
    end;
    procedure MoveOnly(): Text
    var P: TestPage "NRF Card";
    begin
        Store('H1');
        Store('H2');
        P.OpenEdit();
        P.Next();
        exit(Typed(P));
    end;
    procedure OtherControlBeforeNew(): Text
    var P: TestPage "NRF Card"; H: Record "NRF Host"; s: Text;
    begin
        Store('H1');
        P.OpenEdit();
        P.Code2.SetValue('E');
        P.New();
        P.Name.SetValue('N1');
        s := Format(H.Count());
        P.Close();
        exit(s + ' ' + Format(H.Count()));
    end;
    procedure ReopenedNew(): Text
    var P: TestPage "NRF Card"; H: Record "NRF Host"; s: Text;
    begin
        Store('H1');
        Store('H2');
        P.OpenEdit();
        P.Next();
        P.Close();
        P.OpenEdit();
        P.New();
        P.Name.SetValue('N1');
        s := Format(H.Count());
        P.Close();
        exit(s + ' ' + Format(H.Count()));
    end;
    procedure NewTypedNew(): Text
    var P: TestPage "NRF Card"; H: Record "NRF Host";
    begin
        Store('H1');
        P.OpenEdit();
        P.New();
        P.Name.SetValue('N1');
        P.New();
        P.Code2.SetValue('C1');
        exit(Format(H.Count()));
    end;
    procedure PartCallAfterNew(): Text
    var P: TestPage "NRF ListPlus Linked"; H: Record "NRF Host"; s: Text; Shown: Boolean;
    begin
        P.OpenNew();
        P.New();
        Shown := P.Lines.Visible();
        P.Name.SetValue('N1');
        s := Format(H.Count());
        P.Close();
        exit(s + ' ' + Format(H.Count()));
    end;
    procedure ActivateAfterNew(): Text
    var P: TestPage "NRF Card"; H: Record "NRF Host"; s: Text; Shown: Boolean;
    begin
        P.OpenNew();
        P.New();
        P.Code2.Activate();
        s := Format(H.Count());
        P.Close();
        exit(s + ' ' + Format(H.Count()));
    end;
    procedure KeyThenNameAfterNew(): Text
    var P: TestPage "NRF Card"; H: Record "NRF Host"; s: Text; Shown: Boolean;
    begin
        P.OpenNew();
        P.New();
        P."No.".SetValue('K1');
        P.Name.SetValue('N1');
        s := Format(H.Count());
        P.Close();
        exit(s + ' ' + Format(H.Count()));
    end;
    procedure TooLongAfterNew(): Text
    var P: TestPage "NRF Card"; H: Record "NRF Host"; s: Text; Shown: Boolean;
    begin
        P.OpenNew();
        P.New();
        asserterror P.Name.SetValue(PadStr('', 40, 'x'));
        s := Format(H.Count());
        exit(s);
    end;
    procedure BlankKeyRowStored(): Text
    var P: TestPage "NRF Card"; H: Record "NRF Host";
    begin
        Store('');
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        exit(Format(H.Count()));
    end;
    procedure ValueWriteAfterNew(): Text
    var P: TestPage "NRF Card"; H: Record "NRF Host"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.Value := 'N1';
        s := Format(H.Count());
        P.Close();
        exit(s + ' ' + Format(H.Count()));
    end;
    procedure ValueWriteBeforeNew(): Text
    var P: TestPage "NRF Card"; H: Record "NRF Host"; s: Text;
    begin
        Store('H1');
        P.OpenEdit();
        P.Code2.Value := 'E';
        P.New();
        P.Name.SetValue('N1');
        s := Format(H.Count());
        P.Close();
        exit(s + ' ' + Format(H.Count()));
    end;
    procedure SecondFieldAfterSameControl(): Text
    var P: TestPage "NRF Card"; H: Record "NRF Host"; s: Text;
    begin
        Store('H1');
        P.OpenEdit();
        P.Name.SetValue('E');
        P.New();
        P.Name.SetValue('N1');
        P.Code2.SetValue('C1');
        s := Format(H.Count());
        P.Close();
        exit(s + ' ' + Format(H.Count()));
    end;
    procedure PartReadAfterTyped(): Text
    var P: TestPage "NRF Card Lines"; H: Record "NRF Host"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        s := P.Lines.Note.Value();
        H.FindFirst();
        exit(H.Name);
    end;
    procedure FilterBeforeNew(): Text
    var P: TestPage "NRF Card"; H: Record "NRF Host"; s: Text;
    begin
        Store('H1');
        P.OpenEdit();
        P.Filter.Ascending(false);
        P.New();
        P.Name.SetValue('N1');
        s := Format(H.Count());
        P.Close();
        exit(s + ' ' + Format(H.Count()));
    end;
    procedure PartLineBeforeNew(): Text
    var P: TestPage "NRF Card Lines"; H: Record "NRF Host"; s: Text;
    begin
        Store('H1');
        P.OpenEdit();
        P.Lines.Note.SetValue('x');
        P.New();
        P.Name.SetValue('N1');
        s := Format(H.Count());
        P.Close();
        exit(s + ' ' + Format(H.Count()));
    end;
    procedure DecimalHostNew(): Text
    var P: TestPage "NRF Typed Card"; H: Record "NRF Typed Host"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        s := Format(H.Count());
        P.Close();
        exit(s + ' ' + Format(H.Count()));
    end;
}
"#;

/// Corpus PR 2241, "NSI Tests"/Card_NoPart_OpenNew_New: inserted at the SetValue with the name blank, saved at Close.
#[test]
fn a_set_value_after_new_on_a_card_inserts_the_row_with_the_field_blank() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "CardNew")),
        "1[||] 1[|N1|]"
    );
}

/// Corpus PR 2241, "NSI Tests"/Card_NoPart_OpenEdit_HostRow_NameThenNew: the control focused before New() is the one typed into, so no
/// focus change inserts the row; Close does.
#[test]
fn a_set_value_on_the_control_focused_before_new_inserts_at_close() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "CardSameControlBeforeNew")),
        "1[H1|E|] 2[|N1|][H1|E|]"
    );
}

/// Corpus PR 2241, "NSI Tests"/List_OpenNew_New, and corpus:"TPBK Tests"
/// List_NewRow_FocusStaysOnTheOldRowUntilTwoControlsOfTheNewRowTakeIt: a List keeps the focus on the old row.
#[test]
fn a_set_value_after_new_on_a_list_inserts_at_close() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "ListNew")), "0 1[|N1|]");
}

/// Every cell of corpus PR 2241 has the key's control first; on a page whose first field control is another one, where the
/// focus stands after New() is not measured, so main's rule holds (the focus stays on the old row; Close inserts).
#[test]
fn a_page_whose_first_field_is_not_the_key_keeps_the_focus_on_the_old_row() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "CardNameFirst")),
        "0 1[||C1]"
    );
}

/// Only the probe's logging table triggers are measured; an OnInsert that writes a field keeps main's rule (no insert at SetValue).
#[test]
fn a_table_whose_oninsert_writes_a_field_keeps_the_focus_on_the_old_row() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "WritingCardNew")),
        "0 1[|N1|INS]"
    );
}

/// Only a plain ListPart with no trigger or table code is measured; a part page with OnOpenPage keeps main's rule.
#[test]
fn a_part_page_with_a_trigger_keeps_the_focus_on_the_old_row() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "TracedPartCardNew")),
        "0 1[|N1|]"
    );
}

/// No cell moves to another row before New(), so an edit and a move before it keep main's rule.
#[test]
fn an_edit_and_a_row_move_before_new_keep_the_focus_on_the_old_row() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "EditThenMove")), "2 3");
}

/// Nor does any cell move without an edit.
#[test]
fn a_row_move_before_new_keeps_the_focus_on_the_old_row() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "MoveOnly")), "2 3");
}

/// No cell calls the part before New(): the focus may still be in it.
#[test]
fn a_part_call_before_new_keeps_the_focus_on_the_old_row() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "PartLineBeforeNew")),
        "1 2"
    );
}

/// The cells' host fields are Text, Code and Integer over a Code key; a Decimal field keeps main's rule.
#[test]
fn a_host_field_of_an_unmeasured_type_keeps_the_focus_on_the_old_row() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "DecimalHostNew")), "0 1");
}

/// Corpus PR 2241, "NSI Tests"/Card_NoPart_OpenEdit_HostRow_Code2ThenNew: after an edit of the stored row in Code2, the Name
/// SetValue inserts.
#[test]
fn an_edit_in_another_control_before_new_still_inserts_at_the_set_value() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "OtherControlBeforeNew")),
        "2 2"
    );
}

/// A second open of the same TestPage variable is a new run: what the test did on the earlier one does not count.
#[test]
fn a_reopened_page_variable_inserts_at_the_set_value_again() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "ReopenedNew")), "3 3");
}

/// No cell calls New() again after a typed new row, so the second new row keeps main's rule (nothing inserts at the SetValue).
#[test]
fn a_second_new_after_a_typed_new_row_keeps_the_focus_on_the_old_row() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "NewTypedNew")), "2");
}

/// No cell calls a part between New() and the SetValue.
#[test]
fn a_part_call_after_new_keeps_the_focus_on_the_old_row() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "PartCallAfterNew")),
        "0 1"
    );
}

/// No cell activates a control after New().
#[test]
fn activate_after_new_keeps_the_focus_on_the_old_row() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "ActivateAfterNew")),
        "0 0"
    );
}

/// The cells type the key alone after New().
#[test]
fn a_name_typed_after_the_key_keeps_the_focus_on_the_old_row() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "KeyThenNameAfterNew")),
        "0 1"
    );
}

/// No cell types a value the field does not take.
#[test]
fn a_refused_value_after_new_inserts_nothing() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "TooLongAfterNew")), "0");
}

/// No cell has a stored row with the blank key.
#[test]
fn a_stored_blank_key_row_keeps_the_focus_on_the_old_row() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "BlankKeyRowStored")), "1");
}

/// No cell writes a field through Value.
#[test]
fn a_value_write_after_new_keeps_the_focus_on_the_old_row() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "ValueWriteAfterNew")),
        "0 1"
    );
}

/// Nor before New().
#[test]
fn a_value_write_before_new_keeps_the_focus_on_the_old_row() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "ValueWriteBeforeNew")),
        "1 2"
    );
}

/// `*_NameThenNew` types one field; a second one is in no cell.
#[test]
fn a_second_field_after_the_focused_one_keeps_the_focus_on_the_old_row() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "SecondFieldAfterSameControl")),
        "1 2"
    );
}

/// Corpus PR 2241, "NSI Tests"/Card_Linked_OpenNew_New_PartValue: the read saves the edit of the inserted row.
#[test]
fn a_linked_part_field_read_saves_the_typed_new_row() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "PartReadAfterTyped")),
        "N1"
    );
}

/// Corpus PR 2584, "NSI Tests"/Card_Linked_OpenNew_New_{AssertEquals,Caption,GetFilter,Activate,NameAgain,Code2Typed,
/// Code2Value}_PartValue: none of these calls stores anything, and the part read then saves the edit.
#[test]
fn a_call_between_the_typed_new_row_and_the_part_read_keeps_the_save() {
    for (routine, name) in [
        ("PartReadAfterHostAssert", "N1"),
        ("PartReadAfterSameControlTypedAgain", "N2"),
        ("PartReadAfterFilterRead", "N1"),
        ("PartReadAfterActivate", "N1"),
        ("PartReadAfterSecondTyped", "N1"),
        ("PartReadAfterActivateAndType", "N1"),
        ("PartReadAfterActivateAndRetype", "N2"),
        // Corpus PR 2610, *_PageEditable_PartValue and *_NameBlank_PartValue.
        ("PartReadAfterEditable", "N1"),
        ("UnlinkedPartReadAfterCaption", "N1"),
        ("PartReadAfterBlankName", "<>"),
        // *_NameTooLong_PartValue: no error, and the pending edit is dropped.
        ("PartReadAfterTooLongName", "<>"),
    ] {
        assert_eq!(
            al_testkit::text(al_testkit::run_in(SRC, "C", routine)),
            name,
            "{routine}"
        );
    }
}

/// No cell reads a part with a typed getter or restores a Code field to blank: nothing is refused.
#[test]
fn an_unmeasured_typed_getter_or_restore_is_not_refused() {
    for routine in [
        "PartTypedGetterAfterEnabled",
        "PartReadAfterCodeBlankedAgain",
        "PartReadAfterCodeAssignedBlank",
        "SecondPartReadAfterSortAndWrite",
    ] {
        if let Err(e) = al_testkit::run_in(SRC, "C", routine) {
            assert!(!format!("{e:?}").contains("Unsupported"), "{routine}: {e:?}");
        }
    }
}

/// Main has inserted the row when a second field took the focus: the part write runs as there.
#[test]
fn a_part_write_after_a_second_field_is_not_refused() {
    al_testkit::run_in(SRC, "C", "PartNoteAfterSecondField").unwrap();
}

/// The part read after a second field and a restored first one raises nothing (local BC of the 28 series, minor 5: this
/// routine with a page-level `ApplicationArea = All`, and New_SecondFieldRestored_LinesValue with it on the controls, as here).
#[test]
fn a_part_read_after_a_second_field_and_a_restore_runs() {
    let src = crate::with_control_application_area(SRC);
    al_testkit::run_in(&src, "C", "PartReadAfterSecondFieldAndRestore").unwrap();
}

/// A part write keeps main's answer for a new row with a field typed before its key.
#[test]
fn a_part_write_after_the_typed_new_row_is_refused_as_before() {
    for routine in [
        "TooLongPartNoteAfterTyped",
        "PartNoteAssignedAfterTyped",
        "PartNoteAfterServedPartRead",
    ] {
        let e = al_testkit::run_in(SRC, "C", routine).unwrap_err();
        assert!(format!("{e:?}").contains("typed before its key"), "{routine}: {e:?}");
    }
}

/// No cell writes after the edit was dropped.
#[test]
fn a_write_after_a_dropped_edit_is_refused() {
    for routine in ["WriteAfterTooLongName", "WriteAfterPageCallAfterTooLongName"] {
        let e = al_testkit::run_in(SRC, "C", routine).unwrap_err();
        assert!(format!("{e:?}").contains("dropped the new row"), "{routine}: {e:?}");
    }
}

/// The part read after an Enabled() runs and reads a blank note (measured as the restore above).
#[test]
fn a_part_read_after_enabled_runs() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(
            &crate::with_application_area(SRC),
            "C",
            "PartReadAfterEnabled"
        )),
        ""
    );
}

/// The first call on a part stores the edit of the row the SetValue after New() inserted, whatever came between, and Close
/// stores nothing (corpus PR 2805: New_Enabled_LinesValue, New_CodeRestored_LinesValue, New_SecondFieldRestored_LinesValue,
/// New_IntegerRestored_LinesValue, New_FreeAsInteger_FreeValue).
#[test]
fn the_first_part_read_stores_the_typed_new_row_whatever_came_between() {
    let src = crate::with_control_application_area(SRC);
    for (routine, log) in [
        ("LogEnabledPartValue", "H.OnInsert://; call H.OnModify:/N1/; close "),
        ("LogCodeRestoredPartValue", "H.OnInsert://; call H.OnModify://; close "),
        (
            "LogSecondFieldRestoredPartValue",
            "H.OnInsert://; call H.OnModify:/N1/; close ",
        ),
        (
            "LogZeroRestoredPartValue",
            "H.OnInsert://0; call H.OnModify://0; close ",
        ),
        (
            "LogAsIntegerThenValue",
            "H.OnInsert://; integer 10H.OnModify:/N1/; call a close ",
        ),
    ] {
        assert_eq!(
            al_testkit::text(al_testkit::run_in(&src, "C", routine)),
            log,
            "{routine}"
        );
    }
}

/// On a page of two parts the runner inserts the new row at the second SetValue only, BC at the first one
/// (New_SecondFieldRestored_LinesValue): the part read is refused as before, no wrong pass.
#[test]
fn a_part_read_of_a_row_inserted_late_is_refused_as_before() {
    let src = crate::with_application_area(SRC);
    let e = al_testkit::run_in(&src, "C", "TwoPartsSecondFieldRestored").unwrap_err();
    assert!(
        format!("{e:?}").contains("a first field read on a part while its host"),
        "{e:?}"
    );
}

/// No cell calls the filter before New().
#[test]
fn a_filter_call_before_new_keeps_the_focus_on_the_old_row() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "FilterBeforeNew")), "1 2");
}

/// No cell links a part in the FactBoxes to the host.
#[test]
fn a_linked_factbox_part_keeps_the_focus_on_the_old_row() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "FactBoxLinkedPartInsert")),
        "0"
    );
}
