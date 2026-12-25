// What a TestPage reads of a filter its page got from a record or from page code, and what it reads after one and after two
// TestPage SetFilter steps on another field and one over the filter itself. Area: route (trapped Run, PageHandler Run, RunModal)
// x source (the handed record, SetTableView, OnOpenPage, a page action) x writer (SetRange or SetFilter with values, CopyFilter,
// SetView, a RecordRef's SetView) x field type x form (one value, a..b, <>a, a|b) x filter group, on a List; a Card and a
// List with a temporary source with one writer. Generated.
// One entry: `label:first read|after step 1|after step 2|after the step over the filter itself`.
enum 50301 "NB SQZ Level"
{
    value(0; Zero) { }
    value(1; One) { }
}

table 50993 "NB SQZ Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(3; Flag; Boolean) { }
        field(4; Mark; Boolean) { }
        field(5; Status; Option) { OptionMembers = Quote,Order; }
        field(6; Kind; Option) { OptionMembers = First,Second; OptionCaption = 'Alpha,Beta'; }
        field(7; Num; Integer) { }
        field(8; Enm; Enum "NB SQZ Level") { }
        field(9; Cde; Code[10]) { }
        field(10; Txt; Text[20]) { }
        field(11; Dec; Decimal) { }
    }

    keys
    {
        key(PK; "No.", Flag, Status, Kind, Num, Enm) { Clustered = true; }
    }
}

codeunit 50997 "NB SQZ Writer"
{
    SingleInstance = true;

    var
        Entries: Text;
        OpenWriter: Code[10];
        ActWriter: Code[10];
        CurField: Code[10];
        CurHanded: Code[10];
        CurOrder: Integer;
        CurForm: Code[10];
        CurUpdate: Code[10];

    procedure Reset()
    begin
        ClearAll();
    end;

    procedure Add(Value: Text)
    begin
        Entries += Value;
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    /// <summary>What the next open does: the writers of OnOpenPage and of the page action, the field to read, the order.</summary>
    procedure Plan(OnOpen: Code[10]; Act: Code[10]; Fld: Code[10]; Handed: Code[10]; Order: Integer)
    begin
        OpenWriter := OnOpen;
        ActWriter := Act;
        CurField := Fld;
        CurHanded := Handed;
        CurOrder := Order;
        CurForm := 'ONE';
        CurUpdate := '';
    end;

    /// <summary>The form of the filter OnOpenPage or the action writes, and the CurrPage.Update(NO or YES) the action ends with.</summary>
    procedure PlanMore(Form: Code[10]; Upd: Code[10])
    begin
        CurForm := Form;
        CurUpdate := Upd;
    end;

    procedure Update(): Code[10]
    begin
        exit(CurUpdate);
    end;

    procedure ReadField(): Code[10]
    begin
        exit(CurField);
    end;

    procedure HandedField(): Code[10]
    begin
        exit(CurHanded);
    end;

    procedure StepOrder(): Integer
    begin
        exit(CurOrder);
    end;

    procedure Acts(): Boolean
    begin
        exit(ActWriter <> '');
    end;

    procedure PageOpened(var Row: Record "NB SQZ Row")
    begin
        if OpenWriter <> '' then
            Write(Row, OpenWriter, CurField, CurForm, 0);
    end;

    procedure ActionRan(var Row: Record "NB SQZ Row")
    begin
        if ActWriter <> 'NOTHING' then
            Write(Row, ActWriter, CurField, CurForm, 0);
    end;

    /// <summary>Puts the filter Form on field Fld of Row in filter group Group, with method By.</summary>
    procedure Write(var Row: Record "NB SQZ Row"; By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Src: Record "NB SQZ Row";
        Pg: Page "NB SQZ List";
        RR: RecordRef;
    begin
        if By <> 'RANGE' then
            Values(Src, Fld, Form);
        if By = 'RRVIEW' then begin
            RR.GetTable(Row);
            RR.FilterGroup(Group);
            RR.SetView(Src.GetView());
            RR.FilterGroup(0);
            RR.SetTable(Row);
            exit;
        end;
        Row.FilterGroup(Group);
        case By of
            'RANGE':
                Values(Row, Fld, Form);
            'CFILTER':
                CopyOne(Src, Row, Fld);
            'SETVIEW':
                Row.SetView(Src.GetView());
            'COPY':
                Row.Copy(Src);
            'RECFILTER':
                begin
                    Row.Get(2, true, Row.Status::Order, Row.Kind::Second, 2, Row.Enm::One);
                    Row.SetRecFilter();
                end;
            'SELECT':
                Pg.SetSelectionFilter(Row);
        end;
        Row.FilterGroup(0);
    end;

    local procedure Values(var Row: Record "NB SQZ Row"; Fld: Code[10]; Form: Code[10])
    begin
        case Fld of
            'FLAG':
                case Form of
                    'ONE':
                        Row.SetRange(Flag, true);
                    'RNG':
                        Row.SetRange(Flag, false, true);
                    'NE':
                        Row.SetFilter(Flag, '<>%1', true);
                    'OR':
                        Row.SetFilter(Flag, '%1|%2', false, true);
                end;
            'STATUS':
                case Form of
                    'ONE':
                        Row.SetRange(Status, Row.Status::Order);
                    'RNG':
                        Row.SetRange(Status, Row.Status::Quote, Row.Status::Order);
                    'NE':
                        Row.SetFilter(Status, '<>%1', Row.Status::Order);
                    'OR':
                        Row.SetFilter(Status, '%1|%2', Row.Status::Quote, Row.Status::Order);
                end;
            'KIND':
                case Form of
                    'ONE':
                        Row.SetRange(Kind, Row.Kind::Second);
                    'RNG':
                        Row.SetRange(Kind, Row.Kind::First, Row.Kind::Second);
                    'NE':
                        Row.SetFilter(Kind, '<>%1', Row.Kind::Second);
                    'OR':
                        Row.SetFilter(Kind, '%1|%2', Row.Kind::First, Row.Kind::Second);
                end;
            'NUM':
                case Form of
                    'ONE':
                        Row.SetRange(Num, 2);
                    'RNG':
                        Row.SetRange(Num, 1, 2);
                    'NE':
                        Row.SetFilter(Num, '<>%1', 2);
                    'OR':
                        Row.SetFilter(Num, '%1|%2', 1, 2);
                end;
            'ENM':
                case Form of
                    'ONE':
                        Row.SetRange(Enm, Row.Enm::One);
                    'RNG':
                        Row.SetRange(Enm, Row.Enm::Zero, Row.Enm::One);
                    'NE':
                        Row.SetFilter(Enm, '<>%1', Row.Enm::One);
                    'OR':
                        Row.SetFilter(Enm, '%1|%2', Row.Enm::Zero, Row.Enm::One);
                end;
            'CDE':
                case Form of
                    'ONE':
                        Row.SetRange(Cde, 'B');
                    'RNG':
                        Row.SetRange(Cde, 'A', 'B');
                    'NE':
                        Row.SetFilter(Cde, '<>%1', 'B');
                    'OR':
                        Row.SetFilter(Cde, '%1|%2', 'A', 'B');
                end;
            'TXT':
                case Form of
                    'ONE':
                        Row.SetRange(Txt, 'b');
                    'RNG':
                        Row.SetRange(Txt, 'a', 'b');
                    'NE':
                        Row.SetFilter(Txt, '<>%1', 'b');
                    'OR':
                        Row.SetFilter(Txt, '%1|%2', 'a', 'b');
                end;
            'DEC':
                case Form of
                    'ONE':
                        Row.SetRange(Dec, 2.5);
                    'RNG':
                        Row.SetRange(Dec, 1.5, 2.5);
                    'NE':
                        Row.SetFilter(Dec, '<>%1', 2.5);
                    'OR':
                        Row.SetFilter(Dec, '%1|%2', 1.5, 2.5);
                end;
        end;
    end;

    local procedure CopyOne(var Src: Record "NB SQZ Row"; var Row: Record "NB SQZ Row"; Fld: Code[10])
    begin
        case Fld of
            'FLAG':
                Src.CopyFilter(Flag, Row.Flag);
            'STATUS':
                Src.CopyFilter(Status, Row.Status);
            'KIND':
                Src.CopyFilter(Kind, Row.Kind);
            'NUM':
                Src.CopyFilter(Num, Row.Num);
            'ENM':
                Src.CopyFilter(Enm, Row.Enm);
            'CDE':
                Src.CopyFilter(Cde, Row.Cde);
            'TXT':
                Src.CopyFilter(Txt, Row.Txt);
            'DEC':
                Src.CopyFilter(Dec, Row.Dec);
        end;
    end;
}

page 50992 "NB SQZ List"
{
    PageType = List;
    SourceTable = "NB SQZ Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Flag; Rec.Flag) { }
                field(Status; Rec.Status) { }
                field(Kind; Rec.Kind) { }
                field(Num; Rec.Num) { }
                field(Enm; Rec.Enm) { }
                field(Cde; Rec.Cde) { }
                field(Txt; Rec.Txt) { }
                field(Dec; Rec.Dec) { }
                field(Mark; Rec.Mark) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                trigger OnAction()
                var
                    Writer: Codeunit "NB SQZ Writer";
                begin
                    Writer.ActionRan(Rec);
                    case Writer.Update() of
                        'NO':
                            CurrPage.Update(false);
                        'YES':
                            CurrPage.Update(true);
                    end;
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Writer: Codeunit "NB SQZ Writer";
    begin
        Writer.PageOpened(Rec);
    end;
}

page 50993 "NB SQZ Card"
{
    PageType = Card;
    SourceTable = "NB SQZ Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Flag; Rec.Flag) { }
            field(Status; Rec.Status) { }
            field(Kind; Rec.Kind) { }
            field(Num; Rec.Num) { }
            field(Enm; Rec.Enm) { }
            field(Cde; Rec.Cde) { }
            field(Txt; Rec.Txt) { }
            field(Dec; Rec.Dec) { }
            field(Mark; Rec.Mark) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                trigger OnAction()
                var
                    Writer: Codeunit "NB SQZ Writer";
                begin
                    Writer.ActionRan(Rec);
                    case Writer.Update() of
                        'NO':
                            CurrPage.Update(false);
                        'YES':
                            CurrPage.Update(true);
                    end;
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Writer: Codeunit "NB SQZ Writer";
    begin
        Writer.PageOpened(Rec);
    end;
}

page 50994 "NB SQZ Temp"
{
    PageType = List;
    SourceTable = "NB SQZ Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Flag; Rec.Flag) { }
                field(Status; Rec.Status) { }
                field(Kind; Rec.Kind) { }
                field(Num; Rec.Num) { }
                field(Enm; Rec.Enm) { }
                field(Cde; Rec.Cde) { }
                field(Txt; Rec.Txt) { }
                field(Dec; Rec.Dec) { }
                field(Mark; Rec.Mark) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                trigger OnAction()
                var
                    Writer: Codeunit "NB SQZ Writer";
                begin
                    Writer.ActionRan(Rec);
                    case Writer.Update() of
                        'NO':
                            CurrPage.Update(false);
                        'YES':
                            CurrPage.Update(true);
                    end;
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Writer: Codeunit "NB SQZ Writer";
    begin
        Writer.PageOpened(Rec);
    end;
}

codeunit 50989 "NB SQZ Reader"
{
    Access = Internal;

    var
        Writer: Codeunit "NB SQZ Writer";

procedure Read(var P: TestPage "NB SQZ List")
var
    Fld: Code[10];
begin
    Fld := Writer.ReadField();
    if Writer.StepOrder() = 2 then begin
        P.Filter.SetFilter(Mark, 'Yes');
        Add(P, Fld, 'MARK', '|');
    end;
    if Writer.Acts() then
        P.Act.Invoke();
    if Writer.StepOrder() = 2 then
        Add(P, Fld, 'MARK', '|');
    Add(P, Fld, Writer.HandedField(), '');
    if Writer.StepOrder() <> 1 then begin
        P.Filter.SetFilter(Mark, 'Yes');
        Add(P, Fld, 'MARK', '|');
        Add(P, Writer.HandedField(), '', '/');
        P.Filter.SetFilter(Mark, 'No');
        Add(P, Fld, 'MARK', '|');
        Add(P, Writer.HandedField(), '', '/');
    end;
    Over(P, Fld);
    Add(P, Fld, 'MARK', '|');
    Add(P, Writer.HandedField(), '', '/');
    if Writer.StepOrder() = 1 then begin
        P.Filter.SetFilter(Mark, 'Yes');
        Add(P, Fld, 'MARK', '|');
    end;
    Writer.Add(';');
end;

local procedure Add(var P: TestPage "NB SQZ List"; Fld: Code[10]; Second: Code[10]; Before: Text)
begin
    if Fld = '' then
        exit;
    Writer.Add(Before + Get(P, Fld));
    if Second <> '' then
        Writer.Add(',' + Get(P, Second));
end;

local procedure Get(var P: TestPage "NB SQZ List"; Fld: Code[10]): Text
begin
    case Fld of
            'FLAG':
                exit(P.Filter.GetFilter(Flag));
            'STATUS':
                exit(P.Filter.GetFilter(Status));
            'KIND':
                exit(P.Filter.GetFilter(Kind));
            'NUM':
                exit(P.Filter.GetFilter(Num));
            'ENM':
                exit(P.Filter.GetFilter(Enm));
            'CDE':
                exit(P.Filter.GetFilter(Cde));
            'TXT':
                exit(P.Filter.GetFilter(Txt));
            'DEC':
                exit(P.Filter.GetFilter(Dec));
            'MARK':
                exit(P.Filter.GetFilter(Mark));
        end;
end;

local procedure Over(var P: TestPage "NB SQZ List"; Fld: Code[10])
begin
    case Fld of
            'FLAG':
                P.Filter.SetFilter(Flag, 'No');
            'STATUS':
                P.Filter.SetFilter(Status, 'Quote');
            'KIND':
                P.Filter.SetFilter(Kind, 'Alpha');
            'NUM':
                P.Filter.SetFilter(Num, '3');
            'ENM':
                P.Filter.SetFilter(Enm, 'Zero');
            'CDE':
                P.Filter.SetFilter(Cde, 'C');
            'TXT':
                P.Filter.SetFilter(Txt, 'c');
            'DEC':
                P.Filter.SetFilter(Dec, '3.5');
        end;
end;

procedure Read(var P: TestPage "NB SQZ Card")
var
    Fld: Code[10];
begin
    Fld := Writer.ReadField();
    if Writer.StepOrder() = 2 then begin
        P.Filter.SetFilter(Mark, 'Yes');
        Add(P, Fld, 'MARK', '|');
    end;
    if Writer.Acts() then
        P.Act.Invoke();
    if Writer.StepOrder() = 2 then
        Add(P, Fld, 'MARK', '|');
    Add(P, Fld, Writer.HandedField(), '');
    if Writer.StepOrder() <> 1 then begin
        P.Filter.SetFilter(Mark, 'Yes');
        Add(P, Fld, 'MARK', '|');
        Add(P, Writer.HandedField(), '', '/');
        P.Filter.SetFilter(Mark, 'No');
        Add(P, Fld, 'MARK', '|');
        Add(P, Writer.HandedField(), '', '/');
    end;
    Over(P, Fld);
    Add(P, Fld, 'MARK', '|');
    Add(P, Writer.HandedField(), '', '/');
    if Writer.StepOrder() = 1 then begin
        P.Filter.SetFilter(Mark, 'Yes');
        Add(P, Fld, 'MARK', '|');
    end;
    Writer.Add(';');
end;

local procedure Add(var P: TestPage "NB SQZ Card"; Fld: Code[10]; Second: Code[10]; Before: Text)
begin
    if Fld = '' then
        exit;
    Writer.Add(Before + Get(P, Fld));
    if Second <> '' then
        Writer.Add(',' + Get(P, Second));
end;

local procedure Get(var P: TestPage "NB SQZ Card"; Fld: Code[10]): Text
begin
    case Fld of
            'FLAG':
                exit(P.Filter.GetFilter(Flag));
            'STATUS':
                exit(P.Filter.GetFilter(Status));
            'KIND':
                exit(P.Filter.GetFilter(Kind));
            'NUM':
                exit(P.Filter.GetFilter(Num));
            'ENM':
                exit(P.Filter.GetFilter(Enm));
            'CDE':
                exit(P.Filter.GetFilter(Cde));
            'TXT':
                exit(P.Filter.GetFilter(Txt));
            'DEC':
                exit(P.Filter.GetFilter(Dec));
            'MARK':
                exit(P.Filter.GetFilter(Mark));
        end;
end;

local procedure Over(var P: TestPage "NB SQZ Card"; Fld: Code[10])
begin
    case Fld of
            'FLAG':
                P.Filter.SetFilter(Flag, 'No');
            'STATUS':
                P.Filter.SetFilter(Status, 'Quote');
            'KIND':
                P.Filter.SetFilter(Kind, 'Alpha');
            'NUM':
                P.Filter.SetFilter(Num, '3');
            'ENM':
                P.Filter.SetFilter(Enm, 'Zero');
            'CDE':
                P.Filter.SetFilter(Cde, 'C');
            'TXT':
                P.Filter.SetFilter(Txt, 'c');
            'DEC':
                P.Filter.SetFilter(Dec, '3.5');
        end;
end;

procedure Read(var P: TestPage "NB SQZ Temp")
var
    Fld: Code[10];
begin
    Fld := Writer.ReadField();
    if Writer.StepOrder() = 2 then begin
        P.Filter.SetFilter(Mark, 'Yes');
        Add(P, Fld, 'MARK', '|');
    end;
    if Writer.Acts() then
        P.Act.Invoke();
    if Writer.StepOrder() = 2 then
        Add(P, Fld, 'MARK', '|');
    Add(P, Fld, Writer.HandedField(), '');
    if Writer.StepOrder() <> 1 then begin
        P.Filter.SetFilter(Mark, 'Yes');
        Add(P, Fld, 'MARK', '|');
        Add(P, Writer.HandedField(), '', '/');
        P.Filter.SetFilter(Mark, 'No');
        Add(P, Fld, 'MARK', '|');
        Add(P, Writer.HandedField(), '', '/');
    end;
    Over(P, Fld);
    Add(P, Fld, 'MARK', '|');
    Add(P, Writer.HandedField(), '', '/');
    if Writer.StepOrder() = 1 then begin
        P.Filter.SetFilter(Mark, 'Yes');
        Add(P, Fld, 'MARK', '|');
    end;
    Writer.Add(';');
end;

local procedure Add(var P: TestPage "NB SQZ Temp"; Fld: Code[10]; Second: Code[10]; Before: Text)
begin
    if Fld = '' then
        exit;
    Writer.Add(Before + Get(P, Fld));
    if Second <> '' then
        Writer.Add(',' + Get(P, Second));
end;

local procedure Get(var P: TestPage "NB SQZ Temp"; Fld: Code[10]): Text
begin
    case Fld of
            'FLAG':
                exit(P.Filter.GetFilter(Flag));
            'STATUS':
                exit(P.Filter.GetFilter(Status));
            'KIND':
                exit(P.Filter.GetFilter(Kind));
            'NUM':
                exit(P.Filter.GetFilter(Num));
            'ENM':
                exit(P.Filter.GetFilter(Enm));
            'CDE':
                exit(P.Filter.GetFilter(Cde));
            'TXT':
                exit(P.Filter.GetFilter(Txt));
            'DEC':
                exit(P.Filter.GetFilter(Dec));
            'MARK':
                exit(P.Filter.GetFilter(Mark));
        end;
end;

local procedure Over(var P: TestPage "NB SQZ Temp"; Fld: Code[10])
begin
    case Fld of
            'FLAG':
                P.Filter.SetFilter(Flag, 'No');
            'STATUS':
                P.Filter.SetFilter(Status, 'Quote');
            'KIND':
                P.Filter.SetFilter(Kind, 'Alpha');
            'NUM':
                P.Filter.SetFilter(Num, '3');
            'ENM':
                P.Filter.SetFilter(Enm, 'Zero');
            'CDE':
                P.Filter.SetFilter(Cde, 'C');
            'TXT':
                P.Filter.SetFilter(Txt, 'c');
            'DEC':
                P.Filter.SetFilter(Dec, '3.5');
        end;
end;
}

codeunit 50984 "NB SQZ Trap Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Obs: Codeunit "NP Observer";
        Reader: Codeunit "NB SQZ Reader";
        Writer: Codeunit "NB SQZ Writer";

    local procedure Seed()
    var
        Row: Record "NB SQZ Row";
        I: Integer;
    begin
        Obs.Discard();
        Writer.Reset();
        Row.DeleteAll();
        for I := 1 to 4 do begin
            Row.Init();
            Row."No." := I;
            Row.Flag := true;
            Row.Status := Row.Status::Order;
            Row.Kind := Row.Kind::Second;
            Row.Num := I;
            Row.Enm := Row.Enm::One;
            Row.Insert();
        end;
        Commit();
    end;

    [Test]
    procedure SQZ_trap_handed_flag_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_flag_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_flag_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_flag_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_status_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_status_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_status_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_status_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_kind_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_kind_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_kind_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_kind_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_num_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2|2,Yes|2,0|3,0;RNG:1..2|1..2,Yes|1..2,0|3,0;NE:<>2|<>2,Yes|<>2,0|3,0;OR:1|2|1|2,Yes|1|2,0|3,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_num_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2|2,Yes|2,0|3,0;RNG:1..2|1..2,Yes|1..2,0|3,0;NE:<>2|<>2,Yes|<>2,0|3,0;OR:1|2|1|2,Yes|1|2,0|3,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_num_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2|2,Yes|2,0|3,0;RNG:1..2|1..2,Yes|1..2,0|3,0;NE:<>2|<>2,Yes|<>2,0|3,0;OR:1|2|1|2,Yes|1|2,0|3,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_num_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2|2,Yes|2,0|3,0;RNG:1..2|1..2,Yes|1..2,0|3,0;NE:<>2|<>2,Yes|<>2,0|3,0;OR:1|2|1|2,Yes|1|2,0|3,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_enm_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_enm_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_enm_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_enm_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_cde_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RANGE', 'CDE', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RANGE', 'CDE', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RANGE', 'CDE', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RANGE', 'CDE', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:B|B,Yes|B,0|C,0;RNG:A..B|A..B,Yes|A..B,0|C,0;NE:<>B|<>B,Yes|<>B,0|C,0;OR:A|B|A|B,Yes|A|B,0|C,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_cde_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('CFILTER', 'CDE', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('CFILTER', 'CDE', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('CFILTER', 'CDE', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('CFILTER', 'CDE', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:B|B,Yes|B,0|C,0;RNG:A..B|A..B,Yes|A..B,0|C,0;NE:<>B|<>B,Yes|<>B,0|C,0;OR:A|B|A|B,Yes|A|B,0|C,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_cde_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('SETVIEW', 'CDE', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('SETVIEW', 'CDE', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('SETVIEW', 'CDE', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('SETVIEW', 'CDE', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:B|B,Yes|B,0|C,0;RNG:A..B|A..B,Yes|A..B,0|C,0;NE:<>B|<>B,Yes|<>B,0|C,0;OR:A|B|A|B,Yes|A|B,0|C,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_cde_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RRVIEW', 'CDE', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RRVIEW', 'CDE', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RRVIEW', 'CDE', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RRVIEW', 'CDE', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:B|B,Yes|B,0|C,0;RNG:A..B|A..B,Yes|A..B,0|C,0;NE:<>B|<>B,Yes|<>B,0|C,0;OR:A|B|A|B,Yes|A|B,0|C,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_txt_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RANGE', 'TXT', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RANGE', 'TXT', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RANGE', 'TXT', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RANGE', 'TXT', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:b|b,Yes|b,0|c,0;RNG:a..b|a..b,Yes|a..b,0|c,0;NE:<>b|<>b,Yes|<>b,0|c,0;OR:a|b|a|b,Yes|a|b,0|c,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_txt_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('CFILTER', 'TXT', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('CFILTER', 'TXT', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('CFILTER', 'TXT', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('CFILTER', 'TXT', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:b|b,Yes|b,0|c,0;RNG:a..b|a..b,Yes|a..b,0|c,0;NE:<>b|<>b,Yes|<>b,0|c,0;OR:a|b|a|b,Yes|a|b,0|c,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_txt_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('SETVIEW', 'TXT', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('SETVIEW', 'TXT', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('SETVIEW', 'TXT', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('SETVIEW', 'TXT', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:b|b,Yes|b,0|c,0;RNG:a..b|a..b,Yes|a..b,0|c,0;NE:<>b|<>b,Yes|<>b,0|c,0;OR:a|b|a|b,Yes|a|b,0|c,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_txt_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RRVIEW', 'TXT', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RRVIEW', 'TXT', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RRVIEW', 'TXT', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RRVIEW', 'TXT', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:b|b,Yes|b,0|c,0;RNG:a..b|a..b,Yes|a..b,0|c,0;NE:<>b|<>b,Yes|<>b,0|c,0;OR:a|b|a|b,Yes|a|b,0|c,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_dec_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RANGE', 'DEC', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RANGE', 'DEC', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RANGE', 'DEC', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RANGE', 'DEC', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2.5|2.5,Yes|2.5,0|3.5,0;RNG:1.5..2.5|1.5..2.5,Yes|1.5..2.5,0|3.5,0;NE:<>2.5|<>2.5,Yes|<>2.5,0|3.5,0;OR:1.5|2.5|1.5|2.5,Yes|1.5|2.5,0|3.5,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_dec_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('CFILTER', 'DEC', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('CFILTER', 'DEC', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('CFILTER', 'DEC', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('CFILTER', 'DEC', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2.5|2.5,Yes|2.5,0|3.5,0;RNG:1.5..2.5|1.5..2.5,Yes|1.5..2.5,0|3.5,0;NE:<>2.5|<>2.5,Yes|<>2.5,0|3.5,0;OR:1.5|2.5|1.5|2.5,Yes|1.5|2.5,0|3.5,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_dec_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('SETVIEW', 'DEC', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('SETVIEW', 'DEC', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('SETVIEW', 'DEC', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('SETVIEW', 'DEC', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2.5|2.5,Yes|2.5,0|3.5,0;RNG:1.5..2.5|1.5..2.5,Yes|1.5..2.5,0|3.5,0;NE:<>2.5|<>2.5,Yes|<>2.5,0|3.5,0;OR:1.5|2.5|1.5|2.5,Yes|1.5|2.5,0|3.5,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_dec_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RRVIEW', 'DEC', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RRVIEW', 'DEC', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RRVIEW', 'DEC', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RRVIEW', 'DEC', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2.5|2.5,Yes|2.5,0|3.5,0;RNG:1.5..2.5|1.5..2.5,Yes|1.5..2.5,0|3.5,0;NE:<>2.5|<>2.5,Yes|<>2.5,0|3.5,0;OR:1.5|2.5|1.5|2.5,Yes|1.5|2.5,0|3.5,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('COPY', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('COPY', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('COPY', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('COPY', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('COPY', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RECFILTER', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RECFILTER', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RECFILTER', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RECFILTER', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RECFILTER', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_handed_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SELECT', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SELECT', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SELECT', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SELECT', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SELECT', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group2_flag()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 2);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'RNG', 2);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'ONE', 2);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'RNG', 2);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'ONE', 2);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'RNG', 2);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'ONE', 2);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'RNG', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group2_status()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 2);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'RNG', 2);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'ONE', 2);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'RNG', 2);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'ONE', 2);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'RNG', 2);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'ONE', 2);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'RNG', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group2_num()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 2);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'RNG', 2);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'ONE', 2);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'RNG', 2);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'ONE', 2);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'RNG', 2);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'ONE', 2);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'RNG', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:2|2,Yes|2,0|2,0;RANGE-RNG:1..2|1..2,Yes|1..2,0|1..2,0;CFILTER-ONE:2|2,Yes|2,0|2,0;CFILTER-RNG:1..2|1..2,Yes|1..2,0|1..2,0;SETVIEW-ONE:2|2,Yes|2,0|2,0;SETVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;RRVIEW-ONE:2|2,Yes|2,0|2,0;RRVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group3_flag()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 3);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'RNG', 3);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'ONE', 3);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'RNG', 3);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'ONE', 3);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'RNG', 3);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'ONE', 3);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'RNG', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group3_status()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 3);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'RNG', 3);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'ONE', 3);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'RNG', 3);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'ONE', 3);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'RNG', 3);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'ONE', 3);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'RNG', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group3_num()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 3);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'RNG', 3);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'ONE', 3);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'RNG', 3);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'ONE', 3);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'RNG', 3);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'ONE', 3);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'RNG', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:2|2,Yes|2,0|2,0;RANGE-RNG:1..2|1..2,Yes|1..2,0|1..2,0;CFILTER-ONE:2|2,Yes|2,0|2,0;CFILTER-RNG:1..2|1..2,Yes|1..2,0|1..2,0;SETVIEW-ONE:2|2,Yes|2,0|2,0;SETVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;RRVIEW-ONE:2|2,Yes|2,0|2,0;RRVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group4_flag()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 4);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'RNG', 4);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'ONE', 4);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'RNG', 4);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'ONE', 4);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'RNG', 4);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'ONE', 4);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'RNG', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group4_status()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 4);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'RNG', 4);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'ONE', 4);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'RNG', 4);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'ONE', 4);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'RNG', 4);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'ONE', 4);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'RNG', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group4_num()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 4);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'RNG', 4);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'ONE', 4);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'RNG', 4);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'ONE', 4);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'RNG', 4);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'ONE', 4);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'RNG', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:2|2,Yes|2,0|2,0;RANGE-RNG:1..2|1..2,Yes|1..2,0|1..2,0;CFILTER-ONE:2|2,Yes|2,0|2,0;CFILTER-RNG:1..2|1..2,Yes|1..2,0|1..2,0;SETVIEW-ONE:2|2,Yes|2,0|2,0;SETVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;RRVIEW-ONE:2|2,Yes|2,0|2,0;RRVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_none_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_none_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'CFILTER', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'CFILTER', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'CFILTER', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'CFILTER', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'CFILTER', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_none_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'SETVIEW', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'SETVIEW', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'SETVIEW', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'SETVIEW', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'SETVIEW', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_none_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RRVIEW', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RRVIEW', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RRVIEW', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RRVIEW', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RRVIEW', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_none_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'COPY', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'COPY', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'COPY', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'COPY', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'COPY', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_none_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RECFILTER', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RECFILTER', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RECFILTER', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RECFILTER', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RECFILTER', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_none_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'SELECT', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'SELECT', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'SELECT', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'SELECT', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'SELECT', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_flag_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/0;STATUS:1,1|1,Yes/1|1,0/1|0,0/1;KIND:1,1|1,Yes/1|1,0/1|0,0/1;NUM:2,1|2,Yes/1|2,0/1|3,0/1;ENM:1,1|1,Yes/1|1,0/1|0,0/1;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_flag_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'CFILTER', 'FLAG', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'CFILTER', 'STATUS', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'CFILTER', 'KIND', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'CFILTER', 'NUM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'CFILTER', 'ENM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/0;STATUS:1,1|1,Yes/1|1,0/1|0,0/1;KIND:1,1|1,Yes/1|1,0/1|0,0/1;NUM:2,1|2,Yes/1|2,0/1|3,0/1;ENM:1,1|1,Yes/1|1,0/1|0,0/1;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_flag_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'SETVIEW', 'FLAG', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'SETVIEW', 'STATUS', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'SETVIEW', 'KIND', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'SETVIEW', 'NUM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'SETVIEW', 'ENM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/0;STATUS:1,|1,Yes/|1,0/|0,0/;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,|2,Yes/|2,0/|3,0/;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_flag_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RRVIEW', 'FLAG', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RRVIEW', 'STATUS', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RRVIEW', 'KIND', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RRVIEW', 'NUM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RRVIEW', 'ENM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/0;STATUS:1,|1,Yes/|1,0/|0,0/;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,|2,Yes/|2,0/|3,0/;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_status_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/1;STATUS:1,1|1,Yes/1|1,0/1|0,0/0;KIND:1,1|1,Yes/1|1,0/1|0,0/1;NUM:2,1|2,Yes/1|2,0/1|3,0/1;ENM:1,1|1,Yes/1|1,0/1|0,0/1;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_status_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'CFILTER', 'FLAG', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'CFILTER', 'STATUS', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'CFILTER', 'KIND', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'CFILTER', 'NUM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'CFILTER', 'ENM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/1;STATUS:1,1|1,Yes/1|1,0/1|0,0/0;KIND:1,1|1,Yes/1|1,0/1|0,0/1;NUM:2,1|2,Yes/1|2,0/1|3,0/1;ENM:1,1|1,Yes/1|1,0/1|0,0/1;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_status_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'SETVIEW', 'FLAG', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'SETVIEW', 'STATUS', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'SETVIEW', 'KIND', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'SETVIEW', 'NUM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'SETVIEW', 'ENM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,|1,Yes/|1,0/|0,0/;STATUS:1,1|1,Yes/1|1,0/1|0,0/0;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,|2,Yes/|2,0/|3,0/;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_status_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RRVIEW', 'FLAG', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RRVIEW', 'STATUS', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RRVIEW', 'KIND', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RRVIEW', 'NUM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RRVIEW', 'ENM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,|1,Yes/|1,0/|0,0/;STATUS:1,1|1,Yes/1|1,0/1|0,0/0;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,|2,Yes/|2,0/|3,0/;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_num_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,2|1,Yes/2|1,0/2|0,0/2;STATUS:1,2|1,Yes/2|1,0/2|0,0/2;KIND:1,2|1,Yes/2|1,0/2|0,0/2;NUM:2,2|2,Yes/2|2,0/2|3,0/3;ENM:1,2|1,Yes/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_num_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'CFILTER', 'FLAG', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'CFILTER', 'STATUS', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'CFILTER', 'KIND', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'CFILTER', 'NUM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'CFILTER', 'ENM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,2|1,Yes/2|1,0/2|0,0/2;STATUS:1,2|1,Yes/2|1,0/2|0,0/2;KIND:1,2|1,Yes/2|1,0/2|0,0/2;NUM:2,2|2,Yes/2|2,0/2|3,0/3;ENM:1,2|1,Yes/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_num_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'SETVIEW', 'FLAG', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'SETVIEW', 'STATUS', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'SETVIEW', 'KIND', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'SETVIEW', 'NUM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'SETVIEW', 'ENM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,|1,Yes/|1,0/|0,0/;STATUS:1,|1,Yes/|1,0/|0,0/;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,2|2,Yes/2|2,0/2|3,0/3;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_num_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RRVIEW', 'FLAG', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RRVIEW', 'STATUS', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RRVIEW', 'KIND', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RRVIEW', 'NUM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RRVIEW', 'ENM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,|1,Yes/|1,0/|0,0/;STATUS:1,|1,Yes/|1,0/|0,0/;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,2|2,Yes/2|2,0/2|3,0/3;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_open_rec_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RANGE', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_open_rec_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('CFILTER', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('CFILTER', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('CFILTER', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('CFILTER', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('CFILTER', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_open_rec_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SETVIEW', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SETVIEW', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SETVIEW', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SETVIEW', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SETVIEW', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_open_rec_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RRVIEW', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RRVIEW', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RRVIEW', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RRVIEW', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RRVIEW', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_open_rec_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('COPY', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('COPY', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('COPY', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('COPY', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('COPY', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_open_rec_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RECFILTER', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RECFILTER', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RECFILTER', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RECFILTER', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RECFILTER', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_open_rec_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SELECT', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SELECT', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SELECT', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SELECT', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SELECT', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_open_none_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RANGE', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_open_none_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('CFILTER', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('CFILTER', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('CFILTER', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('CFILTER', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('CFILTER', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_open_none_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SETVIEW', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SETVIEW', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SETVIEW', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SETVIEW', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SETVIEW', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_open_none_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RRVIEW', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RRVIEW', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RRVIEW', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RRVIEW', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RRVIEW', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_open_none_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('COPY', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('COPY', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('COPY', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('COPY', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('COPY', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_open_none_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RECFILTER', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RECFILTER', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RECFILTER', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RECFILTER', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RECFILTER', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_open_none_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SELECT', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SELECT', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SELECT', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SELECT', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SELECT', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_view_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RANGE', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RANGE', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_view_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('CFILTER', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('CFILTER', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('CFILTER', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('CFILTER', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('CFILTER', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_view_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('SETVIEW', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('SETVIEW', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('SETVIEW', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('SETVIEW', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('SETVIEW', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_view_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RRVIEW', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RRVIEW', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RRVIEW', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('RRVIEW', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RRVIEW', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_view_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('COPY', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('COPY', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('COPY', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('COPY', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('COPY', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_view_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RECFILTER', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RECFILTER', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RECFILTER', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('RECFILTER', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RECFILTER', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_view_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('SELECT', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('SELECT', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('SELECT', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('SELECT', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('SELECT', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_card_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecCard('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecCard('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecCard('RANGE', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecCard('RANGE', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_temp_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecTemp('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecTemp('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecTemp('RANGE', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecTemp('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecTemp('RANGE', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_together()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', 'STATUS', 0);
        OpenRecList('RANGE', 'ALL', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', 'KIND', 0);
        OpenRecList('RANGE', 'ALL', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', 'NUM', 0);
        OpenRecList('RANGE', 'ALL', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', 'ENM', 0);
        OpenRecList('RANGE', 'ALL', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', 'FLAG', 0);
        OpenRecList('RANGE', 'ALL', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/1;STATUS:1,1|1,Yes/1|1,0/1|0,0/1;KIND:1,2|1,Yes/2|1,0/2|0,0/2;NUM:2,1|2,Yes/1|2,0/1|3,0/1;ENM:1,1|1,Yes/1|1,0/1|0,0/1;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_over_first()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 1);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 1);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 1);
        OpenRecList('RANGE', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 1);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 1);
        OpenRecList('RANGE', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|0,|0,Yes;STATUS:1|0,|0,Yes;KIND:1|0,|0,Yes;NUM:2|3,|3,Yes;ENM:1|0,|0,Yes;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_step_action()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_oedit_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RANGE', '', 'NUM', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        OpenOeditList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_oedit_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('CFILTER', '', 'FLAG', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('CFILTER', '', 'STATUS', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('CFILTER', '', 'KIND', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('CFILTER', '', 'NUM', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('CFILTER', '', 'ENM', '', 0);
        OpenOeditList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_oedit_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SETVIEW', '', 'FLAG', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SETVIEW', '', 'STATUS', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SETVIEW', '', 'KIND', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SETVIEW', '', 'NUM', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SETVIEW', '', 'ENM', '', 0);
        OpenOeditList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_oedit_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RRVIEW', '', 'FLAG', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RRVIEW', '', 'STATUS', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RRVIEW', '', 'KIND', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RRVIEW', '', 'NUM', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RRVIEW', '', 'ENM', '', 0);
        OpenOeditList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_oedit_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('COPY', '', 'FLAG', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('COPY', '', 'STATUS', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('COPY', '', 'KIND', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('COPY', '', 'NUM', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('COPY', '', 'ENM', '', 0);
        OpenOeditList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_oedit_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RECFILTER', '', 'FLAG', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RECFILTER', '', 'STATUS', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RECFILTER', '', 'KIND', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RECFILTER', '', 'NUM', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RECFILTER', '', 'ENM', '', 0);
        OpenOeditList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_oedit_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SELECT', '', 'FLAG', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SELECT', '', 'STATUS', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SELECT', '', 'KIND', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SELECT', '', 'NUM', '', 0);
        OpenOeditList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SELECT', '', 'ENM', '', 0);
        OpenOeditList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_oview_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RANGE', '', 'NUM', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        OpenOviewList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_oview_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('CFILTER', '', 'FLAG', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('CFILTER', '', 'STATUS', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('CFILTER', '', 'KIND', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('CFILTER', '', 'NUM', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('CFILTER', '', 'ENM', '', 0);
        OpenOviewList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_oview_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SETVIEW', '', 'FLAG', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SETVIEW', '', 'STATUS', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SETVIEW', '', 'KIND', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SETVIEW', '', 'NUM', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SETVIEW', '', 'ENM', '', 0);
        OpenOviewList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_oview_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RRVIEW', '', 'FLAG', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RRVIEW', '', 'STATUS', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RRVIEW', '', 'KIND', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RRVIEW', '', 'NUM', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RRVIEW', '', 'ENM', '', 0);
        OpenOviewList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_oview_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('COPY', '', 'FLAG', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('COPY', '', 'STATUS', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('COPY', '', 'KIND', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('COPY', '', 'NUM', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('COPY', '', 'ENM', '', 0);
        OpenOviewList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_oview_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RECFILTER', '', 'FLAG', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RECFILTER', '', 'STATUS', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RECFILTER', '', 'KIND', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RECFILTER', '', 'NUM', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RECFILTER', '', 'ENM', '', 0);
        OpenOviewList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_oview_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SELECT', '', 'FLAG', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SELECT', '', 'STATUS', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SELECT', '', 'KIND', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SELECT', '', 'NUM', '', 0);
        OpenOviewList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SELECT', '', 'ENM', '', 0);
        OpenOviewList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_onew_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RANGE', '', 'NUM', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        OpenOnewList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_onew_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('CFILTER', '', 'FLAG', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('CFILTER', '', 'STATUS', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('CFILTER', '', 'KIND', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('CFILTER', '', 'NUM', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('CFILTER', '', 'ENM', '', 0);
        OpenOnewList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_onew_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SETVIEW', '', 'FLAG', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SETVIEW', '', 'STATUS', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SETVIEW', '', 'KIND', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SETVIEW', '', 'NUM', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SETVIEW', '', 'ENM', '', 0);
        OpenOnewList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_onew_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RRVIEW', '', 'FLAG', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RRVIEW', '', 'STATUS', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RRVIEW', '', 'KIND', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RRVIEW', '', 'NUM', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RRVIEW', '', 'ENM', '', 0);
        OpenOnewList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_onew_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('COPY', '', 'FLAG', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('COPY', '', 'STATUS', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('COPY', '', 'KIND', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('COPY', '', 'NUM', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('COPY', '', 'ENM', '', 0);
        OpenOnewList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_onew_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RECFILTER', '', 'FLAG', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RECFILTER', '', 'STATUS', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RECFILTER', '', 'KIND', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RECFILTER', '', 'NUM', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RECFILTER', '', 'ENM', '', 0);
        OpenOnewList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_onew_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SELECT', '', 'FLAG', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SELECT', '', 'STATUS', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SELECT', '', 'KIND', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SELECT', '', 'NUM', '', 0);
        OpenOnewList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SELECT', '', 'ENM', '', 0);
        OpenOnewList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group2_kind()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'ONE', 2);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'RNG', 2);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'ONE', 2);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'RNG', 2);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'ONE', 2);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'RNG', 2);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'ONE', 2);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'RNG', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group2_enm()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'ONE', 2);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'RNG', 2);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'ONE', 2);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'RNG', 2);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'ONE', 2);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'RNG', 2);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'ONE', 2);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'RNG', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group2_forms()
    begin
        Seed();
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'NE', 2);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'OR', 2);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'NE', 2);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'OR', 2);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'NE', 2);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'OR', 2);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'NE', 2);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'OR', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-NE:<>1|<>1,Yes|<>1,0|<>1,0;FLAG-OR:0|1|0|1,Yes|0|1,0|0|1,0;STATUS-NE:<>1|<>1,Yes|<>1,0|<>1,0;STATUS-OR:0|1|0|1,Yes|0|1,0|0|1,0;KIND-NE:<>1|<>1,Yes|<>1,0|<>1,0;KIND-OR:0|1|0|1,Yes|0|1,0|0|1,0;ENM-NE:<>1|<>1,Yes|<>1,0|<>1,0;ENM-OR:0|1|0|1,Yes|0|1,0|0|1,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group3_kind()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'ONE', 3);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'RNG', 3);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'ONE', 3);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'RNG', 3);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'ONE', 3);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'RNG', 3);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'ONE', 3);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'RNG', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group3_enm()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'ONE', 3);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'RNG', 3);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'ONE', 3);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'RNG', 3);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'ONE', 3);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'RNG', 3);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'ONE', 3);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'RNG', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group3_forms()
    begin
        Seed();
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'NE', 3);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'OR', 3);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'NE', 3);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'OR', 3);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'NE', 3);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'OR', 3);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'NE', 3);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'OR', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-NE:<>1|<>1,Yes|<>1,0|<>1,0;FLAG-OR:0|1|0|1,Yes|0|1,0|0|1,0;STATUS-NE:<>1|<>1,Yes|<>1,0|<>1,0;STATUS-OR:0|1|0|1,Yes|0|1,0|0|1,0;KIND-NE:<>1|<>1,Yes|<>1,0|<>1,0;KIND-OR:0|1|0|1,Yes|0|1,0|0|1,0;ENM-NE:<>1|<>1,Yes|<>1,0|<>1,0;ENM-OR:0|1|0|1,Yes|0|1,0|0|1,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group4_kind()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'ONE', 4);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'RNG', 4);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'ONE', 4);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'RNG', 4);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'ONE', 4);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'RNG', 4);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'ONE', 4);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'RNG', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group4_enm()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'ONE', 4);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'RNG', 4);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'ONE', 4);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'RNG', 4);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'ONE', 4);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'RNG', 4);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'ONE', 4);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'RNG', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_group4_forms()
    begin
        Seed();
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'NE', 4);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'OR', 4);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'NE', 4);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'OR', 4);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'NE', 4);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'OR', 4);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'NE', 4);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'OR', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-NE:<>1|<>1,Yes|<>1,0|<>1,0;FLAG-OR:0|1|0|1,Yes|0|1,0|0|1,0;STATUS-NE:<>1|<>1,Yes|<>1,0|<>1,0;STATUS-OR:0|1|0|1,Yes|0|1,0|0|1,0;KIND-NE:<>1|<>1,Yes|<>1,0|<>1,0;KIND-OR:0|1|0|1,Yes|0|1,0|0|1,0;ENM-NE:<>1|<>1,Yes|<>1,0|<>1,0;ENM-OR:0|1|0|1,Yes|0|1,0|0|1,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_open_rec_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_open_none_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('RNG', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('NE', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('OR', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('RNG', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('NE', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('OR', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('RNG', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('NE', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('OR', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('RNG', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('NE', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('OR', '');
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_view_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RANGE', 'FLAG', 'RNG', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RANGE', 'FLAG', 'NE', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RANGE', 'FLAG', 'OR', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RANGE', 'STATUS', 'RNG', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RANGE', 'STATUS', 'NE', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RANGE', 'STATUS', 'OR', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RANGE', 'KIND', 'RNG', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RANGE', 'KIND', 'NE', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RANGE', 'KIND', 'OR', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RANGE', 'ENM', 'RNG', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RANGE', 'ENM', 'NE', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RANGE', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_action_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('', 'RANGE', 'FLAG', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('', 'RANGE', 'FLAG', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', 'RANGE', 'FLAG', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('', 'RANGE', 'STATUS', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', 'RANGE', 'STATUS', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', 'RANGE', 'STATUS', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('', 'RANGE', 'KIND', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('', 'RANGE', 'KIND', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('', 'RANGE', 'KIND', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('', 'RANGE', 'ENM', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('', 'RANGE', 'ENM', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('', 'RANGE', 'ENM', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_card_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecCard('RANGE', 'FLAG', 'RNG', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecCard('RANGE', 'FLAG', 'NE', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecCard('RANGE', 'FLAG', 'OR', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecCard('RANGE', 'STATUS', 'RNG', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecCard('RANGE', 'STATUS', 'NE', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecCard('RANGE', 'STATUS', 'OR', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecCard('RANGE', 'KIND', 'RNG', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecCard('RANGE', 'KIND', 'NE', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecCard('RANGE', 'KIND', 'OR', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecCard('RANGE', 'ENM', 'RNG', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecCard('RANGE', 'ENM', 'NE', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecCard('RANGE', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_temp_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecTemp('RANGE', 'FLAG', 'RNG', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecTemp('RANGE', 'FLAG', 'NE', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecTemp('RANGE', 'FLAG', 'OR', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecTemp('RANGE', 'STATUS', 'RNG', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecTemp('RANGE', 'STATUS', 'NE', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecTemp('RANGE', 'STATUS', 'OR', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecTemp('RANGE', 'KIND', 'RNG', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecTemp('RANGE', 'KIND', 'NE', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecTemp('RANGE', 'KIND', 'OR', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecTemp('RANGE', 'ENM', 'RNG', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecTemp('RANGE', 'ENM', 'NE', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecTemp('RANGE', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_step_update_no()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_step_only_update_no()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'NOTHING', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'NOTHING', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|,Yes,2|,1/2|,0/2|No,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_step_update_yes()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_step_only_update_yes()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'NOTHING', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'NOTHING', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|,Yes,2|,1/2|,0/2|No,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_card_step_action()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_card_step_update_no()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_card_step_only_update_no()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'NOTHING', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'NOTHING', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|,Yes,2|,1/2|,0/2|No,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_card_step_update_yes()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_card_step_only_update_yes()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'NOTHING', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'NOTHING', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|,Yes,2|,1/2|,0/2|No,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_oview_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('RNG', '');
        OpenOviewList('', '', '', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('NE', '');
        OpenOviewList('', '', '', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('OR', '');
        OpenOviewList('', '', '', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('RNG', '');
        OpenOviewList('', '', '', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('NE', '');
        OpenOviewList('', '', '', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('OR', '');
        OpenOviewList('', '', '', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('RNG', '');
        OpenOviewList('', '', '', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('NE', '');
        OpenOviewList('', '', '', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('OR', '');
        OpenOviewList('', '', '', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('RNG', '');
        OpenOviewList('', '', '', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('NE', '');
        OpenOviewList('', '', '', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('OR', '');
        OpenOviewList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_trap_oview_step_action()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', '', 2);
        OpenOviewList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', '', 2);
        OpenOviewList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', '', 2);
        OpenOviewList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', '', 2);
        OpenOviewList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', '', 2);
        OpenOviewList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11|1,1|1,0|0,0;STATUS:|,Yes|1,11|1,1|1,0|0,0;KIND:|,Yes|1,11|1,1|1,0|0,0;NUM:|,Yes|2,12|2,1|2,0|3,0;ENM:|,Yes|1,11|1,1|1,0|0,0;');
        Obs.Verify();
    end;

    local procedure OpenRecList(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
        P: TestPage "NB SQZ List";
    begin
        Hand(Row, By, Fld, Form, Group);
        P.Trap();
        Page.Run(Page::"NB SQZ List", Row);
        Reader.Read(P);
        P.Close();
    end;

    local procedure OpenNoneList(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
        P: TestPage "NB SQZ List";
    begin
        Hand(Row, By, Fld, Form, Group);
        P.Trap();
        Page.Run(Page::"NB SQZ List");
        Reader.Read(P);
        P.Close();
    end;

    local procedure OpenViewList(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
        Pg: Page "NB SQZ List";
        P: TestPage "NB SQZ List";
    begin
        Hand(Row, By, Fld, Form, Group);
        Pg.SetTableView(Row);
        P.Trap();
        Pg.Run();
        Reader.Read(P);
        P.Close();
    end;

    local procedure OpenRecCard(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
        P: TestPage "NB SQZ Card";
    begin
        Hand(Row, By, Fld, Form, Group);
        P.Trap();
        Page.Run(Page::"NB SQZ Card", Row);
        Reader.Read(P);
        P.Close();
    end;

    local procedure OpenRecTemp(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
        P: TestPage "NB SQZ Temp";
    begin
        Hand(Row, By, Fld, Form, Group);
        P.Trap();
        Page.Run(Page::"NB SQZ Temp", Row);
        Reader.Read(P);
        P.Close();
    end;

    local procedure OpenOeditList(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
        P: TestPage "NB SQZ List";
    begin
        Hand(Row, By, Fld, Form, Group);
        P.OpenEdit();
        Reader.Read(P);
        P.Close();
    end;

    local procedure OpenOviewList(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
        P: TestPage "NB SQZ List";
    begin
        Hand(Row, By, Fld, Form, Group);
        P.OpenView();
        Reader.Read(P);
        P.Close();
    end;

    local procedure OpenOnewList(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
        P: TestPage "NB SQZ List";
    begin
        Hand(Row, By, Fld, Form, Group);
        P.OpenNew();
        Reader.Read(P);
        P.Close();
    end;

    local procedure Hand(var Row: Record "NB SQZ Row"; By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    begin
        if Fld = '' then
            exit;
        if Fld <> 'ALL' then begin
            Writer.Write(Row, By, Fld, Form, Group);
            exit;
        end;
        Writer.Write(Row, By, 'FLAG', Form, Group);
        Writer.Write(Row, By, 'STATUS', Form, Group);
        Writer.Write(Row, By, 'KIND', Form, Group);
        Writer.Write(Row, By, 'NUM', Form, Group);
        Writer.Write(Row, By, 'ENM', Form, Group);
    end;
}

codeunit 50985 "NB SQZ Page Handler Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Obs: Codeunit "NP Observer";
        Reader: Codeunit "NB SQZ Reader";
        Writer: Codeunit "NB SQZ Writer";

    local procedure Seed()
    var
        Row: Record "NB SQZ Row";
        I: Integer;
    begin
        Obs.Discard();
        Writer.Reset();
        Row.DeleteAll();
        for I := 1 to 4 do begin
            Row.Init();
            Row."No." := I;
            Row.Flag := true;
            Row.Status := Row.Status::Order;
            Row.Kind := Row.Kind::Second;
            Row.Num := I;
            Row.Enm := Row.Enm::One;
            Row.Insert();
        end;
        Commit();
    end;

    [PageHandler]
    procedure ListHandler(var P: TestPage "NB SQZ List")
    begin
        Reader.Read(P);
    end;

    [PageHandler]
    procedure CardHandler(var P: TestPage "NB SQZ Card")
    begin
        Reader.Read(P);
    end;

    [PageHandler]
    procedure TempHandler(var P: TestPage "NB SQZ Temp")
    begin
        Reader.Read(P);
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_flag_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_flag_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_flag_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_flag_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_status_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_status_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_status_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_status_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_kind_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_kind_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_kind_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_kind_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_num_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2|2,Yes|2,0|3,0;RNG:1..2|1..2,Yes|1..2,0|3,0;NE:<>2|<>2,Yes|<>2,0|3,0;OR:1|2|1|2,Yes|1|2,0|3,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_num_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2|2,Yes|2,0|3,0;RNG:1..2|1..2,Yes|1..2,0|3,0;NE:<>2|<>2,Yes|<>2,0|3,0;OR:1|2|1|2,Yes|1|2,0|3,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_num_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2|2,Yes|2,0|3,0;RNG:1..2|1..2,Yes|1..2,0|3,0;NE:<>2|<>2,Yes|<>2,0|3,0;OR:1|2|1|2,Yes|1|2,0|3,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_num_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2|2,Yes|2,0|3,0;RNG:1..2|1..2,Yes|1..2,0|3,0;NE:<>2|<>2,Yes|<>2,0|3,0;OR:1|2|1|2,Yes|1|2,0|3,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_enm_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_enm_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_enm_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_enm_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_cde_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RANGE', 'CDE', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RANGE', 'CDE', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RANGE', 'CDE', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RANGE', 'CDE', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:B|B,Yes|B,0|C,0;RNG:A..B|A..B,Yes|A..B,0|C,0;NE:<>B|<>B,Yes|<>B,0|C,0;OR:A|B|A|B,Yes|A|B,0|C,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_cde_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('CFILTER', 'CDE', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('CFILTER', 'CDE', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('CFILTER', 'CDE', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('CFILTER', 'CDE', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:B|B,Yes|B,0|C,0;RNG:A..B|A..B,Yes|A..B,0|C,0;NE:<>B|<>B,Yes|<>B,0|C,0;OR:A|B|A|B,Yes|A|B,0|C,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_cde_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('SETVIEW', 'CDE', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('SETVIEW', 'CDE', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('SETVIEW', 'CDE', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('SETVIEW', 'CDE', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:B|B,Yes|B,0|C,0;RNG:A..B|A..B,Yes|A..B,0|C,0;NE:<>B|<>B,Yes|<>B,0|C,0;OR:A|B|A|B,Yes|A|B,0|C,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_cde_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RRVIEW', 'CDE', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RRVIEW', 'CDE', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RRVIEW', 'CDE', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RRVIEW', 'CDE', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:B|B,Yes|B,0|C,0;RNG:A..B|A..B,Yes|A..B,0|C,0;NE:<>B|<>B,Yes|<>B,0|C,0;OR:A|B|A|B,Yes|A|B,0|C,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_txt_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RANGE', 'TXT', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RANGE', 'TXT', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RANGE', 'TXT', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RANGE', 'TXT', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:b|b,Yes|b,0|c,0;RNG:a..b|a..b,Yes|a..b,0|c,0;NE:<>b|<>b,Yes|<>b,0|c,0;OR:a|b|a|b,Yes|a|b,0|c,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_txt_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('CFILTER', 'TXT', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('CFILTER', 'TXT', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('CFILTER', 'TXT', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('CFILTER', 'TXT', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:b|b,Yes|b,0|c,0;RNG:a..b|a..b,Yes|a..b,0|c,0;NE:<>b|<>b,Yes|<>b,0|c,0;OR:a|b|a|b,Yes|a|b,0|c,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_txt_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('SETVIEW', 'TXT', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('SETVIEW', 'TXT', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('SETVIEW', 'TXT', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('SETVIEW', 'TXT', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:b|b,Yes|b,0|c,0;RNG:a..b|a..b,Yes|a..b,0|c,0;NE:<>b|<>b,Yes|<>b,0|c,0;OR:a|b|a|b,Yes|a|b,0|c,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_txt_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RRVIEW', 'TXT', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RRVIEW', 'TXT', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RRVIEW', 'TXT', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RRVIEW', 'TXT', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:b|b,Yes|b,0|c,0;RNG:a..b|a..b,Yes|a..b,0|c,0;NE:<>b|<>b,Yes|<>b,0|c,0;OR:a|b|a|b,Yes|a|b,0|c,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_dec_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RANGE', 'DEC', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RANGE', 'DEC', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RANGE', 'DEC', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RANGE', 'DEC', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2.5|2.5,Yes|2.5,0|3.5,0;RNG:1.5..2.5|1.5..2.5,Yes|1.5..2.5,0|3.5,0;NE:<>2.5|<>2.5,Yes|<>2.5,0|3.5,0;OR:1.5|2.5|1.5|2.5,Yes|1.5|2.5,0|3.5,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_dec_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('CFILTER', 'DEC', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('CFILTER', 'DEC', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('CFILTER', 'DEC', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('CFILTER', 'DEC', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2.5|2.5,Yes|2.5,0|3.5,0;RNG:1.5..2.5|1.5..2.5,Yes|1.5..2.5,0|3.5,0;NE:<>2.5|<>2.5,Yes|<>2.5,0|3.5,0;OR:1.5|2.5|1.5|2.5,Yes|1.5|2.5,0|3.5,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_dec_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('SETVIEW', 'DEC', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('SETVIEW', 'DEC', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('SETVIEW', 'DEC', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('SETVIEW', 'DEC', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2.5|2.5,Yes|2.5,0|3.5,0;RNG:1.5..2.5|1.5..2.5,Yes|1.5..2.5,0|3.5,0;NE:<>2.5|<>2.5,Yes|<>2.5,0|3.5,0;OR:1.5|2.5|1.5|2.5,Yes|1.5|2.5,0|3.5,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_dec_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RRVIEW', 'DEC', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RRVIEW', 'DEC', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RRVIEW', 'DEC', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RRVIEW', 'DEC', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2.5|2.5,Yes|2.5,0|3.5,0;RNG:1.5..2.5|1.5..2.5,Yes|1.5..2.5,0|3.5,0;NE:<>2.5|<>2.5,Yes|<>2.5,0|3.5,0;OR:1.5|2.5|1.5|2.5,Yes|1.5|2.5,0|3.5,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('COPY', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('COPY', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('COPY', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('COPY', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('COPY', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RECFILTER', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RECFILTER', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RECFILTER', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RECFILTER', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RECFILTER', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_handed_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SELECT', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SELECT', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SELECT', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SELECT', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SELECT', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group2_flag()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 2);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'RNG', 2);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'ONE', 2);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'RNG', 2);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'ONE', 2);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'RNG', 2);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'ONE', 2);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'RNG', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group2_status()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 2);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'RNG', 2);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'ONE', 2);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'RNG', 2);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'ONE', 2);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'RNG', 2);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'ONE', 2);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'RNG', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group2_num()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 2);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'RNG', 2);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'ONE', 2);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'RNG', 2);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'ONE', 2);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'RNG', 2);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'ONE', 2);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'RNG', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:2|2,Yes|2,0|2,0;RANGE-RNG:1..2|1..2,Yes|1..2,0|1..2,0;CFILTER-ONE:2|2,Yes|2,0|2,0;CFILTER-RNG:1..2|1..2,Yes|1..2,0|1..2,0;SETVIEW-ONE:2|2,Yes|2,0|2,0;SETVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;RRVIEW-ONE:2|2,Yes|2,0|2,0;RRVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group3_flag()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 3);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'RNG', 3);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'ONE', 3);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'RNG', 3);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'ONE', 3);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'RNG', 3);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'ONE', 3);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'RNG', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group3_status()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 3);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'RNG', 3);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'ONE', 3);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'RNG', 3);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'ONE', 3);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'RNG', 3);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'ONE', 3);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'RNG', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group3_num()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 3);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'RNG', 3);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'ONE', 3);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'RNG', 3);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'ONE', 3);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'RNG', 3);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'ONE', 3);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'RNG', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:2|2,Yes|2,0|2,0;RANGE-RNG:1..2|1..2,Yes|1..2,0|1..2,0;CFILTER-ONE:2|2,Yes|2,0|2,0;CFILTER-RNG:1..2|1..2,Yes|1..2,0|1..2,0;SETVIEW-ONE:2|2,Yes|2,0|2,0;SETVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;RRVIEW-ONE:2|2,Yes|2,0|2,0;RRVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group4_flag()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 4);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'RNG', 4);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'ONE', 4);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'RNG', 4);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'ONE', 4);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'RNG', 4);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'ONE', 4);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'RNG', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group4_status()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 4);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'RNG', 4);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'ONE', 4);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'RNG', 4);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'ONE', 4);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'RNG', 4);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'ONE', 4);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'RNG', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group4_num()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 4);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'RNG', 4);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'ONE', 4);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'RNG', 4);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'ONE', 4);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'RNG', 4);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'ONE', 4);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'RNG', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:2|2,Yes|2,0|2,0;RANGE-RNG:1..2|1..2,Yes|1..2,0|1..2,0;CFILTER-ONE:2|2,Yes|2,0|2,0;CFILTER-RNG:1..2|1..2,Yes|1..2,0|1..2,0;SETVIEW-ONE:2|2,Yes|2,0|2,0;SETVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;RRVIEW-ONE:2|2,Yes|2,0|2,0;RRVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_none_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_none_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'CFILTER', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'CFILTER', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'CFILTER', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'CFILTER', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'CFILTER', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_none_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'SETVIEW', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'SETVIEW', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'SETVIEW', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'SETVIEW', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'SETVIEW', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_none_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RRVIEW', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RRVIEW', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RRVIEW', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RRVIEW', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RRVIEW', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_none_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'COPY', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'COPY', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'COPY', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'COPY', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'COPY', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_none_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RECFILTER', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RECFILTER', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RECFILTER', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RECFILTER', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RECFILTER', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_none_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'SELECT', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'SELECT', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'SELECT', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'SELECT', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'SELECT', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_flag_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/0;STATUS:1,1|1,Yes/1|1,0/1|0,0/1;KIND:1,1|1,Yes/1|1,0/1|0,0/1;NUM:2,1|2,Yes/1|2,0/1|3,0/1;ENM:1,1|1,Yes/1|1,0/1|0,0/1;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_flag_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'CFILTER', 'FLAG', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'CFILTER', 'STATUS', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'CFILTER', 'KIND', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'CFILTER', 'NUM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'CFILTER', 'ENM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/0;STATUS:1,1|1,Yes/1|1,0/1|0,0/1;KIND:1,1|1,Yes/1|1,0/1|0,0/1;NUM:2,1|2,Yes/1|2,0/1|3,0/1;ENM:1,1|1,Yes/1|1,0/1|0,0/1;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_flag_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'SETVIEW', 'FLAG', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'SETVIEW', 'STATUS', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'SETVIEW', 'KIND', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'SETVIEW', 'NUM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'SETVIEW', 'ENM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/0;STATUS:1,|1,Yes/|1,0/|0,0/;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,|2,Yes/|2,0/|3,0/;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_flag_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RRVIEW', 'FLAG', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RRVIEW', 'STATUS', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RRVIEW', 'KIND', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RRVIEW', 'NUM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RRVIEW', 'ENM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/0;STATUS:1,|1,Yes/|1,0/|0,0/;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,|2,Yes/|2,0/|3,0/;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_status_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/1;STATUS:1,1|1,Yes/1|1,0/1|0,0/0;KIND:1,1|1,Yes/1|1,0/1|0,0/1;NUM:2,1|2,Yes/1|2,0/1|3,0/1;ENM:1,1|1,Yes/1|1,0/1|0,0/1;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_status_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'CFILTER', 'FLAG', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'CFILTER', 'STATUS', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'CFILTER', 'KIND', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'CFILTER', 'NUM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'CFILTER', 'ENM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/1;STATUS:1,1|1,Yes/1|1,0/1|0,0/0;KIND:1,1|1,Yes/1|1,0/1|0,0/1;NUM:2,1|2,Yes/1|2,0/1|3,0/1;ENM:1,1|1,Yes/1|1,0/1|0,0/1;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_status_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'SETVIEW', 'FLAG', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'SETVIEW', 'STATUS', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'SETVIEW', 'KIND', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'SETVIEW', 'NUM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'SETVIEW', 'ENM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,|1,Yes/|1,0/|0,0/;STATUS:1,1|1,Yes/1|1,0/1|0,0/0;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,|2,Yes/|2,0/|3,0/;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_status_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RRVIEW', 'FLAG', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RRVIEW', 'STATUS', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RRVIEW', 'KIND', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RRVIEW', 'NUM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RRVIEW', 'ENM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,|1,Yes/|1,0/|0,0/;STATUS:1,1|1,Yes/1|1,0/1|0,0/0;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,|2,Yes/|2,0/|3,0/;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_num_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,2|1,Yes/2|1,0/2|0,0/2;STATUS:1,2|1,Yes/2|1,0/2|0,0/2;KIND:1,2|1,Yes/2|1,0/2|0,0/2;NUM:2,2|2,Yes/2|2,0/2|3,0/3;ENM:1,2|1,Yes/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_num_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'CFILTER', 'FLAG', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'CFILTER', 'STATUS', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'CFILTER', 'KIND', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'CFILTER', 'NUM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'CFILTER', 'ENM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,2|1,Yes/2|1,0/2|0,0/2;STATUS:1,2|1,Yes/2|1,0/2|0,0/2;KIND:1,2|1,Yes/2|1,0/2|0,0/2;NUM:2,2|2,Yes/2|2,0/2|3,0/3;ENM:1,2|1,Yes/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_num_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'SETVIEW', 'FLAG', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'SETVIEW', 'STATUS', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'SETVIEW', 'KIND', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'SETVIEW', 'NUM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'SETVIEW', 'ENM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,|1,Yes/|1,0/|0,0/;STATUS:1,|1,Yes/|1,0/|0,0/;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,2|2,Yes/2|2,0/2|3,0/3;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_num_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RRVIEW', 'FLAG', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RRVIEW', 'STATUS', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RRVIEW', 'KIND', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RRVIEW', 'NUM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RRVIEW', 'ENM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,|1,Yes/|1,0/|0,0/;STATUS:1,|1,Yes/|1,0/|0,0/;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,2|2,Yes/2|2,0/2|3,0/3;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_open_rec_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RANGE', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_open_rec_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('CFILTER', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('CFILTER', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('CFILTER', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('CFILTER', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('CFILTER', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_open_rec_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SETVIEW', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SETVIEW', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SETVIEW', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SETVIEW', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SETVIEW', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_open_rec_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RRVIEW', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RRVIEW', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RRVIEW', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RRVIEW', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RRVIEW', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_open_rec_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('COPY', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('COPY', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('COPY', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('COPY', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('COPY', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_open_rec_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RECFILTER', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RECFILTER', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RECFILTER', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RECFILTER', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RECFILTER', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_open_rec_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SELECT', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SELECT', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SELECT', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SELECT', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SELECT', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_open_none_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RANGE', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_open_none_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('CFILTER', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('CFILTER', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('CFILTER', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('CFILTER', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('CFILTER', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_open_none_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SETVIEW', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SETVIEW', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SETVIEW', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SETVIEW', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SETVIEW', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_open_none_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RRVIEW', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RRVIEW', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RRVIEW', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RRVIEW', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RRVIEW', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_open_none_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('COPY', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('COPY', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('COPY', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('COPY', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('COPY', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_open_none_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RECFILTER', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RECFILTER', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RECFILTER', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RECFILTER', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RECFILTER', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_open_none_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SELECT', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SELECT', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SELECT', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SELECT', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SELECT', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_view_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RANGE', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RANGE', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_view_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('CFILTER', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('CFILTER', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('CFILTER', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('CFILTER', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('CFILTER', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_view_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('SETVIEW', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('SETVIEW', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('SETVIEW', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('SETVIEW', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('SETVIEW', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_view_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RRVIEW', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RRVIEW', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RRVIEW', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('RRVIEW', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RRVIEW', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_view_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('COPY', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('COPY', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('COPY', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('COPY', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('COPY', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_view_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RECFILTER', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RECFILTER', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RECFILTER', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('RECFILTER', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RECFILTER', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_view_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('SELECT', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('SELECT', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('SELECT', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('SELECT', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('SELECT', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure SQZ_ph_card_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecCard('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecCard('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecCard('RANGE', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecCard('RANGE', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('TempHandler')]
    procedure SQZ_ph_temp_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecTemp('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecTemp('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecTemp('RANGE', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecTemp('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecTemp('RANGE', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_together()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', 'STATUS', 0);
        OpenRecList('RANGE', 'ALL', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', 'KIND', 0);
        OpenRecList('RANGE', 'ALL', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', 'NUM', 0);
        OpenRecList('RANGE', 'ALL', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', 'ENM', 0);
        OpenRecList('RANGE', 'ALL', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', 'FLAG', 0);
        OpenRecList('RANGE', 'ALL', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/1;STATUS:1,1|1,Yes/1|1,0/1|0,0/1;KIND:1,2|1,Yes/2|1,0/2|0,0/2;NUM:2,1|2,Yes/1|2,0/1|3,0/1;ENM:1,1|1,Yes/1|1,0/1|0,0/1;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_over_first()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 1);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 1);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 1);
        OpenRecList('RANGE', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 1);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 1);
        OpenRecList('RANGE', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|0,|0,Yes;STATUS:1|0,|0,Yes;KIND:1|0,|0,Yes;NUM:2|3,|3,Yes;ENM:1|0,|0,Yes;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_step_action()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group2_kind()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'ONE', 2);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'RNG', 2);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'ONE', 2);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'RNG', 2);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'ONE', 2);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'RNG', 2);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'ONE', 2);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'RNG', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group2_enm()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'ONE', 2);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'RNG', 2);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'ONE', 2);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'RNG', 2);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'ONE', 2);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'RNG', 2);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'ONE', 2);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'RNG', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group2_forms()
    begin
        Seed();
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'NE', 2);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'OR', 2);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'NE', 2);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'OR', 2);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'NE', 2);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'OR', 2);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'NE', 2);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'OR', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-NE:<>1|<>1,Yes|<>1,0|<>1,0;FLAG-OR:0|1|0|1,Yes|0|1,0|0|1,0;STATUS-NE:<>1|<>1,Yes|<>1,0|<>1,0;STATUS-OR:0|1|0|1,Yes|0|1,0|0|1,0;KIND-NE:<>1|<>1,Yes|<>1,0|<>1,0;KIND-OR:0|1|0|1,Yes|0|1,0|0|1,0;ENM-NE:<>1|<>1,Yes|<>1,0|<>1,0;ENM-OR:0|1|0|1,Yes|0|1,0|0|1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group3_kind()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'ONE', 3);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'RNG', 3);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'ONE', 3);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'RNG', 3);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'ONE', 3);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'RNG', 3);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'ONE', 3);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'RNG', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group3_enm()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'ONE', 3);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'RNG', 3);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'ONE', 3);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'RNG', 3);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'ONE', 3);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'RNG', 3);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'ONE', 3);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'RNG', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group3_forms()
    begin
        Seed();
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'NE', 3);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'OR', 3);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'NE', 3);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'OR', 3);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'NE', 3);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'OR', 3);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'NE', 3);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'OR', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-NE:<>1|<>1,Yes|<>1,0|<>1,0;FLAG-OR:0|1|0|1,Yes|0|1,0|0|1,0;STATUS-NE:<>1|<>1,Yes|<>1,0|<>1,0;STATUS-OR:0|1|0|1,Yes|0|1,0|0|1,0;KIND-NE:<>1|<>1,Yes|<>1,0|<>1,0;KIND-OR:0|1|0|1,Yes|0|1,0|0|1,0;ENM-NE:<>1|<>1,Yes|<>1,0|<>1,0;ENM-OR:0|1|0|1,Yes|0|1,0|0|1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group4_kind()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'ONE', 4);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'RNG', 4);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'ONE', 4);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'RNG', 4);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'ONE', 4);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'RNG', 4);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'ONE', 4);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'RNG', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group4_enm()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'ONE', 4);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'RNG', 4);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'ONE', 4);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'RNG', 4);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'ONE', 4);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'RNG', 4);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'ONE', 4);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'RNG', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_group4_forms()
    begin
        Seed();
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'NE', 4);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'OR', 4);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'NE', 4);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'OR', 4);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'NE', 4);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'OR', 4);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'NE', 4);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'OR', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-NE:<>1|<>1,Yes|<>1,0|<>1,0;FLAG-OR:0|1|0|1,Yes|0|1,0|0|1,0;STATUS-NE:<>1|<>1,Yes|<>1,0|<>1,0;STATUS-OR:0|1|0|1,Yes|0|1,0|0|1,0;KIND-NE:<>1|<>1,Yes|<>1,0|<>1,0;KIND-OR:0|1|0|1,Yes|0|1,0|0|1,0;ENM-NE:<>1|<>1,Yes|<>1,0|<>1,0;ENM-OR:0|1|0|1,Yes|0|1,0|0|1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_open_rec_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_open_none_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('RNG', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('NE', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('OR', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('RNG', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('NE', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('OR', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('RNG', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('NE', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('OR', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('RNG', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('NE', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('OR', '');
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_view_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RANGE', 'FLAG', 'RNG', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RANGE', 'FLAG', 'NE', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RANGE', 'FLAG', 'OR', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RANGE', 'STATUS', 'RNG', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RANGE', 'STATUS', 'NE', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RANGE', 'STATUS', 'OR', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RANGE', 'KIND', 'RNG', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RANGE', 'KIND', 'NE', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RANGE', 'KIND', 'OR', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RANGE', 'ENM', 'RNG', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RANGE', 'ENM', 'NE', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RANGE', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_action_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('', 'RANGE', 'FLAG', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('', 'RANGE', 'FLAG', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', 'RANGE', 'FLAG', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('', 'RANGE', 'STATUS', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', 'RANGE', 'STATUS', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', 'RANGE', 'STATUS', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('', 'RANGE', 'KIND', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('', 'RANGE', 'KIND', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('', 'RANGE', 'KIND', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('', 'RANGE', 'ENM', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('', 'RANGE', 'ENM', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('', 'RANGE', 'ENM', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure SQZ_ph_card_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecCard('RANGE', 'FLAG', 'RNG', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecCard('RANGE', 'FLAG', 'NE', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecCard('RANGE', 'FLAG', 'OR', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecCard('RANGE', 'STATUS', 'RNG', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecCard('RANGE', 'STATUS', 'NE', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecCard('RANGE', 'STATUS', 'OR', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecCard('RANGE', 'KIND', 'RNG', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecCard('RANGE', 'KIND', 'NE', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecCard('RANGE', 'KIND', 'OR', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecCard('RANGE', 'ENM', 'RNG', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecCard('RANGE', 'ENM', 'NE', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecCard('RANGE', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('TempHandler')]
    procedure SQZ_ph_temp_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecTemp('RANGE', 'FLAG', 'RNG', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecTemp('RANGE', 'FLAG', 'NE', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecTemp('RANGE', 'FLAG', 'OR', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecTemp('RANGE', 'STATUS', 'RNG', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecTemp('RANGE', 'STATUS', 'NE', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecTemp('RANGE', 'STATUS', 'OR', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecTemp('RANGE', 'KIND', 'RNG', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecTemp('RANGE', 'KIND', 'NE', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecTemp('RANGE', 'KIND', 'OR', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecTemp('RANGE', 'ENM', 'RNG', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecTemp('RANGE', 'ENM', 'NE', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecTemp('RANGE', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_step_update_no()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_step_only_update_no()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'NOTHING', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'NOTHING', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|,Yes,2|,1/2|,0/2|No,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_step_update_yes()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_ph_step_only_update_yes()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'NOTHING', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'NOTHING', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|,Yes,2|,1/2|,0/2|No,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure SQZ_ph_card_step_action()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure SQZ_ph_card_step_update_no()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure SQZ_ph_card_step_only_update_no()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'NOTHING', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'NOTHING', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|,Yes,2|,1/2|,0/2|No,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure SQZ_ph_card_step_update_yes()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure SQZ_ph_card_step_only_update_yes()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'NOTHING', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'NOTHING', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|,Yes,2|,1/2|,0/2|No,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;');
        Obs.Verify();
    end;

    local procedure OpenRecList(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
    begin
        Hand(Row, By, Fld, Form, Group);
        Page.Run(Page::"NB SQZ List", Row);
    end;

    local procedure OpenNoneList(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
    begin
        Hand(Row, By, Fld, Form, Group);
        Page.Run(Page::"NB SQZ List");
    end;

    local procedure OpenViewList(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
        Pg: Page "NB SQZ List";
    begin
        Hand(Row, By, Fld, Form, Group);
        Pg.SetTableView(Row);
        Pg.Run();
    end;

    local procedure OpenRecCard(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
    begin
        Hand(Row, By, Fld, Form, Group);
        Page.Run(Page::"NB SQZ Card", Row);
    end;

    local procedure OpenRecTemp(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
    begin
        Hand(Row, By, Fld, Form, Group);
        Page.Run(Page::"NB SQZ Temp", Row);
    end;

    local procedure Hand(var Row: Record "NB SQZ Row"; By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    begin
        if Fld = '' then
            exit;
        if Fld <> 'ALL' then begin
            Writer.Write(Row, By, Fld, Form, Group);
            exit;
        end;
        Writer.Write(Row, By, 'FLAG', Form, Group);
        Writer.Write(Row, By, 'STATUS', Form, Group);
        Writer.Write(Row, By, 'KIND', Form, Group);
        Writer.Write(Row, By, 'NUM', Form, Group);
        Writer.Write(Row, By, 'ENM', Form, Group);
    end;
}

codeunit 50986 "NB SQZ Modal Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Obs: Codeunit "NP Observer";
        Reader: Codeunit "NB SQZ Reader";
        Writer: Codeunit "NB SQZ Writer";

    local procedure Seed()
    var
        Row: Record "NB SQZ Row";
        I: Integer;
    begin
        Obs.Discard();
        Writer.Reset();
        Row.DeleteAll();
        for I := 1 to 4 do begin
            Row.Init();
            Row."No." := I;
            Row.Flag := true;
            Row.Status := Row.Status::Order;
            Row.Kind := Row.Kind::Second;
            Row.Num := I;
            Row.Enm := Row.Enm::One;
            Row.Insert();
        end;
        Commit();
    end;

    [ModalPageHandler]
    procedure ListHandler(var P: TestPage "NB SQZ List")
    begin
        Reader.Read(P);
    end;

    [ModalPageHandler]
    procedure CardHandler(var P: TestPage "NB SQZ Card")
    begin
        Reader.Read(P);
    end;

    [ModalPageHandler]
    procedure TempHandler(var P: TestPage "NB SQZ Temp")
    begin
        Reader.Read(P);
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_flag_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_flag_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_flag_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_flag_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_status_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_status_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_status_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_status_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_kind_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_kind_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_kind_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_kind_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_num_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2|2,Yes|2,0|3,0;RNG:1..2|1..2,Yes|1..2,0|3,0;NE:<>2|<>2,Yes|<>2,0|3,0;OR:1|2|1|2,Yes|1|2,0|3,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_num_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2|2,Yes|2,0|3,0;RNG:1..2|1..2,Yes|1..2,0|3,0;NE:<>2|<>2,Yes|<>2,0|3,0;OR:1|2|1|2,Yes|1|2,0|3,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_num_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2|2,Yes|2,0|3,0;RNG:1..2|1..2,Yes|1..2,0|3,0;NE:<>2|<>2,Yes|<>2,0|3,0;OR:1|2|1|2,Yes|1|2,0|3,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_num_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2|2,Yes|2,0|3,0;RNG:1..2|1..2,Yes|1..2,0|3,0;NE:<>2|<>2,Yes|<>2,0|3,0;OR:1|2|1|2,Yes|1|2,0|3,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_enm_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_enm_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_enm_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_enm_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:1|1,Yes|1,0|0,0;RNG:0..1|0..1,Yes|0..1,0|0,0;NE:<>1|<>1,Yes|<>1,0|0,0;OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_cde_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RANGE', 'CDE', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RANGE', 'CDE', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RANGE', 'CDE', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RANGE', 'CDE', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:B|B,Yes|B,0|C,0;RNG:A..B|A..B,Yes|A..B,0|C,0;NE:<>B|<>B,Yes|<>B,0|C,0;OR:A|B|A|B,Yes|A|B,0|C,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_cde_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('CFILTER', 'CDE', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('CFILTER', 'CDE', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('CFILTER', 'CDE', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('CFILTER', 'CDE', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:B|B,Yes|B,0|C,0;RNG:A..B|A..B,Yes|A..B,0|C,0;NE:<>B|<>B,Yes|<>B,0|C,0;OR:A|B|A|B,Yes|A|B,0|C,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_cde_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('SETVIEW', 'CDE', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('SETVIEW', 'CDE', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('SETVIEW', 'CDE', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('SETVIEW', 'CDE', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:B|B,Yes|B,0|C,0;RNG:A..B|A..B,Yes|A..B,0|C,0;NE:<>B|<>B,Yes|<>B,0|C,0;OR:A|B|A|B,Yes|A|B,0|C,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_cde_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RRVIEW', 'CDE', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RRVIEW', 'CDE', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RRVIEW', 'CDE', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'CDE', '', 0);
        OpenRecList('RRVIEW', 'CDE', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:B|B,Yes|B,0|C,0;RNG:A..B|A..B,Yes|A..B,0|C,0;NE:<>B|<>B,Yes|<>B,0|C,0;OR:A|B|A|B,Yes|A|B,0|C,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_txt_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RANGE', 'TXT', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RANGE', 'TXT', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RANGE', 'TXT', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RANGE', 'TXT', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:b|b,Yes|b,0|c,0;RNG:a..b|a..b,Yes|a..b,0|c,0;NE:<>b|<>b,Yes|<>b,0|c,0;OR:a|b|a|b,Yes|a|b,0|c,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_txt_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('CFILTER', 'TXT', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('CFILTER', 'TXT', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('CFILTER', 'TXT', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('CFILTER', 'TXT', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:b|b,Yes|b,0|c,0;RNG:a..b|a..b,Yes|a..b,0|c,0;NE:<>b|<>b,Yes|<>b,0|c,0;OR:a|b|a|b,Yes|a|b,0|c,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_txt_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('SETVIEW', 'TXT', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('SETVIEW', 'TXT', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('SETVIEW', 'TXT', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('SETVIEW', 'TXT', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:b|b,Yes|b,0|c,0;RNG:a..b|a..b,Yes|a..b,0|c,0;NE:<>b|<>b,Yes|<>b,0|c,0;OR:a|b|a|b,Yes|a|b,0|c,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_txt_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RRVIEW', 'TXT', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RRVIEW', 'TXT', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RRVIEW', 'TXT', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'TXT', '', 0);
        OpenRecList('RRVIEW', 'TXT', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:b|b,Yes|b,0|c,0;RNG:a..b|a..b,Yes|a..b,0|c,0;NE:<>b|<>b,Yes|<>b,0|c,0;OR:a|b|a|b,Yes|a|b,0|c,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_dec_range()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RANGE', 'DEC', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RANGE', 'DEC', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RANGE', 'DEC', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RANGE', 'DEC', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2.5|2.5,Yes|2.5,0|3.5,0;RNG:1.5..2.5|1.5..2.5,Yes|1.5..2.5,0|3.5,0;NE:<>2.5|<>2.5,Yes|<>2.5,0|3.5,0;OR:1.5|2.5|1.5|2.5,Yes|1.5|2.5,0|3.5,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_dec_cfilter()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('CFILTER', 'DEC', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('CFILTER', 'DEC', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('CFILTER', 'DEC', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('CFILTER', 'DEC', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2.5|2.5,Yes|2.5,0|3.5,0;RNG:1.5..2.5|1.5..2.5,Yes|1.5..2.5,0|3.5,0;NE:<>2.5|<>2.5,Yes|<>2.5,0|3.5,0;OR:1.5|2.5|1.5|2.5,Yes|1.5|2.5,0|3.5,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_dec_setview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('SETVIEW', 'DEC', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('SETVIEW', 'DEC', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('SETVIEW', 'DEC', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('SETVIEW', 'DEC', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2.5|2.5,Yes|2.5,0|3.5,0;RNG:1.5..2.5|1.5..2.5,Yes|1.5..2.5,0|3.5,0;NE:<>2.5|<>2.5,Yes|<>2.5,0|3.5,0;OR:1.5|2.5|1.5|2.5,Yes|1.5|2.5,0|3.5,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_dec_rrview()
    begin
        Seed();
        Writer.Add('ONE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RRVIEW', 'DEC', 'ONE', 0);
        Writer.Add('RNG:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RRVIEW', 'DEC', 'RNG', 0);
        Writer.Add('NE:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RRVIEW', 'DEC', 'NE', 0);
        Writer.Add('OR:');
        Writer.Plan('', '', 'DEC', '', 0);
        OpenRecList('RRVIEW', 'DEC', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'ONE:2.5|2.5,Yes|2.5,0|3.5,0;RNG:1.5..2.5|1.5..2.5,Yes|1.5..2.5,0|3.5,0;NE:<>2.5|<>2.5,Yes|<>2.5,0|3.5,0;OR:1.5|2.5|1.5|2.5,Yes|1.5|2.5,0|3.5,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('COPY', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('COPY', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('COPY', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('COPY', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('COPY', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RECFILTER', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RECFILTER', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RECFILTER', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RECFILTER', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RECFILTER', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_handed_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SELECT', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SELECT', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SELECT', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SELECT', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SELECT', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group2_flag()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 2);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'RNG', 2);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'ONE', 2);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'RNG', 2);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'ONE', 2);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'RNG', 2);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'ONE', 2);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'RNG', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group2_status()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 2);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'RNG', 2);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'ONE', 2);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'RNG', 2);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'ONE', 2);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'RNG', 2);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'ONE', 2);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'RNG', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group2_num()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 2);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'RNG', 2);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'ONE', 2);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'RNG', 2);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'ONE', 2);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'RNG', 2);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'ONE', 2);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'RNG', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:2|2,Yes|2,0|2,0;RANGE-RNG:1..2|1..2,Yes|1..2,0|1..2,0;CFILTER-ONE:2|2,Yes|2,0|2,0;CFILTER-RNG:1..2|1..2,Yes|1..2,0|1..2,0;SETVIEW-ONE:2|2,Yes|2,0|2,0;SETVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;RRVIEW-ONE:2|2,Yes|2,0|2,0;RRVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group3_flag()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 3);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'RNG', 3);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'ONE', 3);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'RNG', 3);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'ONE', 3);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'RNG', 3);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'ONE', 3);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'RNG', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group3_status()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 3);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'RNG', 3);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'ONE', 3);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'RNG', 3);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'ONE', 3);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'RNG', 3);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'ONE', 3);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'RNG', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group3_num()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 3);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'RNG', 3);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'ONE', 3);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'RNG', 3);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'ONE', 3);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'RNG', 3);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'ONE', 3);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'RNG', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:2|2,Yes|2,0|2,0;RANGE-RNG:1..2|1..2,Yes|1..2,0|1..2,0;CFILTER-ONE:2|2,Yes|2,0|2,0;CFILTER-RNG:1..2|1..2,Yes|1..2,0|1..2,0;SETVIEW-ONE:2|2,Yes|2,0|2,0;SETVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;RRVIEW-ONE:2|2,Yes|2,0|2,0;RRVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group4_flag()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 4);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'RNG', 4);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'ONE', 4);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('CFILTER', 'FLAG', 'RNG', 4);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'ONE', 4);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('SETVIEW', 'FLAG', 'RNG', 4);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'ONE', 4);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RRVIEW', 'FLAG', 'RNG', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group4_status()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 4);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'RNG', 4);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'ONE', 4);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('CFILTER', 'STATUS', 'RNG', 4);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'ONE', 4);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('SETVIEW', 'STATUS', 'RNG', 4);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'ONE', 4);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RRVIEW', 'STATUS', 'RNG', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group4_num()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 4);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RANGE', 'NUM', 'RNG', 4);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'ONE', 4);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('CFILTER', 'NUM', 'RNG', 4);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'ONE', 4);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('SETVIEW', 'NUM', 'RNG', 4);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'ONE', 4);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecList('RRVIEW', 'NUM', 'RNG', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:2|2,Yes|2,0|2,0;RANGE-RNG:1..2|1..2,Yes|1..2,0|1..2,0;CFILTER-ONE:2|2,Yes|2,0|2,0;CFILTER-RNG:1..2|1..2,Yes|1..2,0|1..2,0;SETVIEW-ONE:2|2,Yes|2,0|2,0;SETVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;RRVIEW-ONE:2|2,Yes|2,0|2,0;RRVIEW-RNG:1..2|1..2,Yes|1..2,0|1..2,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_none_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_none_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'CFILTER', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'CFILTER', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'CFILTER', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'CFILTER', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'CFILTER', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_none_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'SETVIEW', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'SETVIEW', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'SETVIEW', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'SETVIEW', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'SETVIEW', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_none_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RRVIEW', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RRVIEW', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RRVIEW', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RRVIEW', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RRVIEW', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_none_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'COPY', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'COPY', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'COPY', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'COPY', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'COPY', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_none_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RECFILTER', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RECFILTER', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RECFILTER', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RECFILTER', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RECFILTER', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_none_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'SELECT', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'SELECT', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'SELECT', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'SELECT', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'SELECT', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_flag_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/0;STATUS:1,1|1,Yes/1|1,0/1|0,0/1;KIND:1,1|1,Yes/1|1,0/1|0,0/1;NUM:2,1|2,Yes/1|2,0/1|3,0/1;ENM:1,1|1,Yes/1|1,0/1|0,0/1;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_flag_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'CFILTER', 'FLAG', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'CFILTER', 'STATUS', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'CFILTER', 'KIND', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'CFILTER', 'NUM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'CFILTER', 'ENM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/0;STATUS:1,1|1,Yes/1|1,0/1|0,0/1;KIND:1,1|1,Yes/1|1,0/1|0,0/1;NUM:2,1|2,Yes/1|2,0/1|3,0/1;ENM:1,1|1,Yes/1|1,0/1|0,0/1;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_flag_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'SETVIEW', 'FLAG', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'SETVIEW', 'STATUS', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'SETVIEW', 'KIND', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'SETVIEW', 'NUM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'SETVIEW', 'ENM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/0;STATUS:1,|1,Yes/|1,0/|0,0/;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,|2,Yes/|2,0/|3,0/;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_flag_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RRVIEW', 'FLAG', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RRVIEW', 'STATUS', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RRVIEW', 'KIND', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RRVIEW', 'NUM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RRVIEW', 'ENM', 'FLAG', 0);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/0;STATUS:1,|1,Yes/|1,0/|0,0/;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,|2,Yes/|2,0/|3,0/;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_status_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/1;STATUS:1,1|1,Yes/1|1,0/1|0,0/0;KIND:1,1|1,Yes/1|1,0/1|0,0/1;NUM:2,1|2,Yes/1|2,0/1|3,0/1;ENM:1,1|1,Yes/1|1,0/1|0,0/1;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_status_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'CFILTER', 'FLAG', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'CFILTER', 'STATUS', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'CFILTER', 'KIND', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'CFILTER', 'NUM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'CFILTER', 'ENM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/1;STATUS:1,1|1,Yes/1|1,0/1|0,0/0;KIND:1,1|1,Yes/1|1,0/1|0,0/1;NUM:2,1|2,Yes/1|2,0/1|3,0/1;ENM:1,1|1,Yes/1|1,0/1|0,0/1;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_status_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'SETVIEW', 'FLAG', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'SETVIEW', 'STATUS', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'SETVIEW', 'KIND', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'SETVIEW', 'NUM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'SETVIEW', 'ENM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,|1,Yes/|1,0/|0,0/;STATUS:1,1|1,Yes/1|1,0/1|0,0/0;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,|2,Yes/|2,0/|3,0/;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_status_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RRVIEW', 'FLAG', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RRVIEW', 'STATUS', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RRVIEW', 'KIND', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RRVIEW', 'NUM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RRVIEW', 'ENM', 'STATUS', 0);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,|1,Yes/|1,0/|0,0/;STATUS:1,1|1,Yes/1|1,0/1|0,0/0;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,|2,Yes/|2,0/|3,0/;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_num_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,2|1,Yes/2|1,0/2|0,0/2;STATUS:1,2|1,Yes/2|1,0/2|0,0/2;KIND:1,2|1,Yes/2|1,0/2|0,0/2;NUM:2,2|2,Yes/2|2,0/2|3,0/3;ENM:1,2|1,Yes/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_num_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'CFILTER', 'FLAG', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'CFILTER', 'STATUS', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'CFILTER', 'KIND', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'CFILTER', 'NUM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'CFILTER', 'ENM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,2|1,Yes/2|1,0/2|0,0/2;STATUS:1,2|1,Yes/2|1,0/2|0,0/2;KIND:1,2|1,Yes/2|1,0/2|0,0/2;NUM:2,2|2,Yes/2|2,0/2|3,0/3;ENM:1,2|1,Yes/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_num_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'SETVIEW', 'FLAG', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'SETVIEW', 'STATUS', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'SETVIEW', 'KIND', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'SETVIEW', 'NUM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'SETVIEW', 'ENM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,|1,Yes/|1,0/|0,0/;STATUS:1,|1,Yes/|1,0/|0,0/;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,2|2,Yes/2|2,0/2|3,0/3;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_num_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RRVIEW', 'FLAG', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RRVIEW', 'STATUS', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RRVIEW', 'KIND', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RRVIEW', 'NUM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RRVIEW', 'ENM', 'NUM', 0);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,|1,Yes/|1,0/|0,0/;STATUS:1,|1,Yes/|1,0/|0,0/;KIND:1,|1,Yes/|1,0/|0,0/;NUM:2,2|2,Yes/2|2,0/2|3,0/3;ENM:1,|1,Yes/|1,0/|0,0/;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_open_rec_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RANGE', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_open_rec_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('CFILTER', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('CFILTER', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('CFILTER', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('CFILTER', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('CFILTER', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_open_rec_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SETVIEW', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SETVIEW', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SETVIEW', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SETVIEW', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SETVIEW', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_open_rec_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RRVIEW', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RRVIEW', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RRVIEW', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RRVIEW', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RRVIEW', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_open_rec_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('COPY', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('COPY', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('COPY', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('COPY', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('COPY', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_open_rec_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RECFILTER', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RECFILTER', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RECFILTER', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RECFILTER', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RECFILTER', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_open_rec_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SELECT', '', 'FLAG', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SELECT', '', 'STATUS', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SELECT', '', 'KIND', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SELECT', '', 'NUM', '', 0);
        OpenRecList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SELECT', '', 'ENM', '', 0);
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_open_none_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RANGE', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_open_none_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('CFILTER', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('CFILTER', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('CFILTER', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('CFILTER', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('CFILTER', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_open_none_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SETVIEW', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SETVIEW', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SETVIEW', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SETVIEW', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SETVIEW', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_open_none_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RRVIEW', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RRVIEW', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RRVIEW', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RRVIEW', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RRVIEW', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_open_none_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('COPY', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('COPY', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('COPY', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('COPY', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('COPY', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_open_none_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('RECFILTER', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('RECFILTER', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('RECFILTER', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('RECFILTER', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('RECFILTER', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_open_none_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('SELECT', '', 'FLAG', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS:');
        Writer.Plan('SELECT', '', 'STATUS', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND:');
        Writer.Plan('SELECT', '', 'KIND', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('NUM:');
        Writer.Plan('SELECT', '', 'NUM', '', 0);
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM:');
        Writer.Plan('SELECT', '', 'ENM', '', 0);
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_view_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RANGE', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RANGE', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_view_cfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('CFILTER', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('CFILTER', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('CFILTER', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('CFILTER', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('CFILTER', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_view_setview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('SETVIEW', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('SETVIEW', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('SETVIEW', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('SETVIEW', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('SETVIEW', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_view_rrview()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RRVIEW', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RRVIEW', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RRVIEW', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('RRVIEW', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RRVIEW', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_view_copy()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('COPY', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('COPY', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('COPY', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('COPY', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('COPY', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_view_recfilter()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RECFILTER', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RECFILTER', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RECFILTER', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('RECFILTER', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RECFILTER', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_view_select()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('SELECT', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('SELECT', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('SELECT', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenViewList('SELECT', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('SELECT', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:0|0,Yes|0,0|0,0;STATUS:0|0,Yes|0,0|0,0;KIND:0|0,Yes|0,0|0,0;NUM:0|0,Yes|0,0|3,0;ENM:0|0,Yes|0,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure SQZ_modal_card_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecCard('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecCard('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecCard('RANGE', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecCard('RANGE', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('TempHandler')]
    procedure SQZ_modal_temp_range()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecTemp('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecTemp('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecTemp('RANGE', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 0);
        OpenRecTemp('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecTemp('RANGE', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|1,Yes|1,0|0,0;STATUS:1|1,Yes|1,0|0,0;KIND:1|1,Yes|1,0|0,0;NUM:2|2,Yes|2,0|3,0;ENM:1|1,Yes|1,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_together()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', 'STATUS', 0);
        OpenRecList('RANGE', 'ALL', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', 'KIND', 0);
        OpenRecList('RANGE', 'ALL', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', 'NUM', 0);
        OpenRecList('RANGE', 'ALL', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', 'ENM', 0);
        OpenRecList('RANGE', 'ALL', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', 'FLAG', 0);
        OpenRecList('RANGE', 'ALL', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1,1|1,Yes/1|1,0/1|0,0/1;STATUS:1,1|1,Yes/1|1,0/1|0,0/1;KIND:1,2|1,Yes/2|1,0/2|0,0/2;NUM:2,1|2,Yes/1|2,0/1|3,0/1;ENM:1,1|1,Yes/1|1,0/1|0,0/1;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_over_first()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', '', 'FLAG', '', 1);
        OpenRecList('RANGE', 'FLAG', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', '', 'STATUS', '', 1);
        OpenRecList('RANGE', 'STATUS', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', '', 'KIND', '', 1);
        OpenRecList('RANGE', 'KIND', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', '', 'NUM', '', 1);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', '', 'ENM', '', 1);
        OpenRecList('RANGE', 'ENM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:1|0,|0,Yes;STATUS:1|0,|0,Yes;KIND:1|0,|0,Yes;NUM:2|3,|3,Yes;ENM:1|0,|0,Yes;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_step_action()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group2_kind()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'ONE', 2);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'RNG', 2);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'ONE', 2);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'RNG', 2);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'ONE', 2);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'RNG', 2);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'ONE', 2);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'RNG', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group2_enm()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'ONE', 2);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'RNG', 2);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'ONE', 2);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'RNG', 2);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'ONE', 2);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'RNG', 2);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'ONE', 2);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'RNG', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group2_forms()
    begin
        Seed();
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'NE', 2);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'OR', 2);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'NE', 2);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'OR', 2);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'NE', 2);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'OR', 2);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'NE', 2);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'OR', 2);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-NE:<>1|<>1,Yes|<>1,0|<>1,0;FLAG-OR:0|1|0|1,Yes|0|1,0|0|1,0;STATUS-NE:<>1|<>1,Yes|<>1,0|<>1,0;STATUS-OR:0|1|0|1,Yes|0|1,0|0|1,0;KIND-NE:<>1|<>1,Yes|<>1,0|<>1,0;KIND-OR:0|1|0|1,Yes|0|1,0|0|1,0;ENM-NE:<>1|<>1,Yes|<>1,0|<>1,0;ENM-OR:0|1|0|1,Yes|0|1,0|0|1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group3_kind()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'ONE', 3);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'RNG', 3);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'ONE', 3);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'RNG', 3);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'ONE', 3);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'RNG', 3);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'ONE', 3);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'RNG', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group3_enm()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'ONE', 3);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'RNG', 3);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'ONE', 3);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'RNG', 3);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'ONE', 3);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'RNG', 3);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'ONE', 3);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'RNG', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group3_forms()
    begin
        Seed();
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'NE', 3);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'OR', 3);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'NE', 3);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'OR', 3);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'NE', 3);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'OR', 3);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'NE', 3);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'OR', 3);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-NE:<>1|<>1,Yes|<>1,0|<>1,0;FLAG-OR:0|1|0|1,Yes|0|1,0|0|1,0;STATUS-NE:<>1|<>1,Yes|<>1,0|<>1,0;STATUS-OR:0|1|0|1,Yes|0|1,0|0|1,0;KIND-NE:<>1|<>1,Yes|<>1,0|<>1,0;KIND-OR:0|1|0|1,Yes|0|1,0|0|1,0;ENM-NE:<>1|<>1,Yes|<>1,0|<>1,0;ENM-OR:0|1|0|1,Yes|0|1,0|0|1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group4_kind()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'ONE', 4);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'RNG', 4);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'ONE', 4);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('CFILTER', 'KIND', 'RNG', 4);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'ONE', 4);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('SETVIEW', 'KIND', 'RNG', 4);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'ONE', 4);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RRVIEW', 'KIND', 'RNG', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group4_enm()
    begin
        Seed();
        Writer.Add('RANGE-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'ONE', 4);
        Writer.Add('RANGE-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'RNG', 4);
        Writer.Add('CFILTER-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'ONE', 4);
        Writer.Add('CFILTER-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('CFILTER', 'ENM', 'RNG', 4);
        Writer.Add('SETVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'ONE', 4);
        Writer.Add('SETVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('SETVIEW', 'ENM', 'RNG', 4);
        Writer.Add('RRVIEW-ONE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'ONE', 4);
        Writer.Add('RRVIEW-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RRVIEW', 'ENM', 'RNG', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'RANGE-ONE:1|1,Yes|1,0|1,0;RANGE-RNG:0..1|0..1,Yes|0..1,0|0..1,0;CFILTER-ONE:1|1,Yes|1,0|1,0;CFILTER-RNG:0..1|0..1,Yes|0..1,0|0..1,0;SETVIEW-ONE:1|1,Yes|1,0|1,0;SETVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;RRVIEW-ONE:1|1,Yes|1,0|1,0;RRVIEW-RNG:0..1|0..1,Yes|0..1,0|0..1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_group4_forms()
    begin
        Seed();
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'NE', 4);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecList('RANGE', 'FLAG', 'OR', 4);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'NE', 4);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecList('RANGE', 'STATUS', 'OR', 4);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'NE', 4);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecList('RANGE', 'KIND', 'OR', 4);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'NE', 4);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecList('RANGE', 'ENM', 'OR', 4);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-NE:<>1|<>1,Yes|<>1,0|<>1,0;FLAG-OR:0|1|0|1,Yes|0|1,0|0|1,0;STATUS-NE:<>1|<>1,Yes|<>1,0|<>1,0;STATUS-OR:0|1|0|1,Yes|0|1,0|0|1,0;KIND-NE:<>1|<>1,Yes|<>1,0|<>1,0;KIND-OR:0|1|0|1,Yes|0|1,0|0|1,0;ENM-NE:<>1|<>1,Yes|<>1,0|<>1,0;ENM-OR:0|1|0|1,Yes|0|1,0|0|1,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_open_rec_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_open_none_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('RNG', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('NE', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('RANGE', '', 'FLAG', '', 0);
        Writer.PlanMore('OR', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('RNG', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('NE', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('RANGE', '', 'STATUS', '', 0);
        Writer.PlanMore('OR', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('RNG', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('NE', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('RANGE', '', 'KIND', '', 0);
        Writer.PlanMore('OR', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('RNG', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('NE', '');
        OpenNoneList('', '', '', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('RANGE', '', 'ENM', '', 0);
        Writer.PlanMore('OR', '');
        OpenNoneList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_view_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RANGE', 'FLAG', 'RNG', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RANGE', 'FLAG', 'NE', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenViewList('RANGE', 'FLAG', 'OR', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RANGE', 'STATUS', 'RNG', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RANGE', 'STATUS', 'NE', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenViewList('RANGE', 'STATUS', 'OR', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RANGE', 'KIND', 'RNG', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RANGE', 'KIND', 'NE', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenViewList('RANGE', 'KIND', 'OR', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RANGE', 'ENM', 'RNG', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RANGE', 'ENM', 'NE', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenViewList('RANGE', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_action_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('', 'RANGE', 'FLAG', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('', 'RANGE', 'FLAG', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', 'RANGE', 'FLAG', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('', 'RANGE', 'STATUS', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', 'RANGE', 'STATUS', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', 'RANGE', 'STATUS', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('', 'RANGE', 'KIND', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('', 'RANGE', 'KIND', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('', 'RANGE', 'KIND', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('', 'RANGE', 'ENM', '', 0);
        Writer.PlanMore('RNG', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('', 'RANGE', 'ENM', '', 0);
        Writer.PlanMore('NE', '');
        OpenRecList('', '', '', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('', 'RANGE', 'ENM', '', 0);
        Writer.PlanMore('OR', '');
        OpenRecList('', '', '', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure SQZ_modal_card_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecCard('RANGE', 'FLAG', 'RNG', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecCard('RANGE', 'FLAG', 'NE', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecCard('RANGE', 'FLAG', 'OR', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecCard('RANGE', 'STATUS', 'RNG', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecCard('RANGE', 'STATUS', 'NE', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecCard('RANGE', 'STATUS', 'OR', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecCard('RANGE', 'KIND', 'RNG', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecCard('RANGE', 'KIND', 'NE', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecCard('RANGE', 'KIND', 'OR', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecCard('RANGE', 'ENM', 'RNG', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecCard('RANGE', 'ENM', 'NE', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecCard('RANGE', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('TempHandler')]
    procedure SQZ_modal_temp_forms()
    begin
        Seed();
        Writer.Add('FLAG-RNG:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecTemp('RANGE', 'FLAG', 'RNG', 0);
        Writer.Add('FLAG-NE:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecTemp('RANGE', 'FLAG', 'NE', 0);
        Writer.Add('FLAG-OR:');
        Writer.Plan('', '', 'FLAG', '', 0);
        OpenRecTemp('RANGE', 'FLAG', 'OR', 0);
        Writer.Add('STATUS-RNG:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecTemp('RANGE', 'STATUS', 'RNG', 0);
        Writer.Add('STATUS-NE:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecTemp('RANGE', 'STATUS', 'NE', 0);
        Writer.Add('STATUS-OR:');
        Writer.Plan('', '', 'STATUS', '', 0);
        OpenRecTemp('RANGE', 'STATUS', 'OR', 0);
        Writer.Add('KIND-RNG:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecTemp('RANGE', 'KIND', 'RNG', 0);
        Writer.Add('KIND-NE:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecTemp('RANGE', 'KIND', 'NE', 0);
        Writer.Add('KIND-OR:');
        Writer.Plan('', '', 'KIND', '', 0);
        OpenRecTemp('RANGE', 'KIND', 'OR', 0);
        Writer.Add('ENM-RNG:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecTemp('RANGE', 'ENM', 'RNG', 0);
        Writer.Add('ENM-NE:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecTemp('RANGE', 'ENM', 'NE', 0);
        Writer.Add('ENM-OR:');
        Writer.Plan('', '', 'ENM', '', 0);
        OpenRecTemp('RANGE', 'ENM', 'OR', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG-RNG:0..1|0..1,Yes|0..1,0|0,0;FLAG-NE:<>1|<>1,Yes|<>1,0|0,0;FLAG-OR:No|Yes|No|Yes,Yes|No|Yes,0|0,0;STATUS-RNG:0..1|0..1,Yes|0..1,0|0,0;STATUS-NE:<>1|<>1,Yes|<>1,0|0,0;STATUS-OR:Quote|Order|Quote|Order,Yes|Quote|Order,0|0,0;KIND-RNG:0..1|0..1,Yes|0..1,0|0,0;KIND-NE:<>1|<>1,Yes|<>1,0|0,0;KIND-OR:Alpha|Beta|Alpha|Beta,Yes|Alpha|Beta,0|0,0;ENM-RNG:0..1|0..1,Yes|0..1,0|0,0;ENM-NE:<>1|<>1,Yes|<>1,0|0,0;ENM-OR:Zero|One|Zero|One,Yes|Zero|One,0|0,0;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_step_update_no()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_step_only_update_no()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'NOTHING', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'NOTHING', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|,Yes,2|,1/2|,0/2|No,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_step_update_yes()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure SQZ_modal_step_only_update_yes()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'NOTHING', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'NOTHING', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecList('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|,Yes,2|,1/2|,0/2|No,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure SQZ_modal_card_step_action()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure SQZ_modal_card_step_update_no()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure SQZ_modal_card_step_only_update_no()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'NOTHING', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'NOTHING', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'NO');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|,Yes,2|,1/2|,0/2|No,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure SQZ_modal_card_step_update_yes()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'RANGE', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('STATUS:');
        Writer.Plan('', 'RANGE', 'STATUS', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('KIND:');
        Writer.Plan('', 'RANGE', 'KIND', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'RANGE', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('ENM:');
        Writer.Plan('', 'RANGE', 'ENM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;STATUS:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;KIND:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;ENM:|,Yes|1,11,2|1,1/2|1,0/2|0,0/2;');
        Obs.Verify();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure SQZ_modal_card_step_only_update_yes()
    begin
        Seed();
        Writer.Add('FLAG:');
        Writer.Plan('', 'NOTHING', 'FLAG', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Writer.Add('NUM:');
        Writer.Plan('', 'NOTHING', 'NUM', 'NUM', 2);
        Writer.PlanMore('ONE', 'YES');
        OpenRecCard('RANGE', 'NUM', 'ONE', 0);
        Obs.Observe('at', Writer.Take());
        Obs.Expect('at', 'FLAG:|,Yes|,Yes,2|,1/2|,0/2|No,0/2;NUM:|2,Yes|2,Yes2,2|2,1/2|2,0/2|3,0/3;');
        Obs.Verify();
    end;

    local procedure OpenRecList(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
    begin
        Hand(Row, By, Fld, Form, Group);
        Page.RunModal(Page::"NB SQZ List", Row);
    end;

    local procedure OpenNoneList(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
    begin
        Hand(Row, By, Fld, Form, Group);
        Page.RunModal(Page::"NB SQZ List");
    end;

    local procedure OpenViewList(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
        Pg: Page "NB SQZ List";
    begin
        Hand(Row, By, Fld, Form, Group);
        Pg.SetTableView(Row);
        Pg.RunModal();
    end;

    local procedure OpenRecCard(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
    begin
        Hand(Row, By, Fld, Form, Group);
        Page.RunModal(Page::"NB SQZ Card", Row);
    end;

    local procedure OpenRecTemp(By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    var
        Row: Record "NB SQZ Row";
    begin
        Hand(Row, By, Fld, Form, Group);
        Page.RunModal(Page::"NB SQZ Temp", Row);
    end;

    local procedure Hand(var Row: Record "NB SQZ Row"; By: Code[10]; Fld: Code[10]; Form: Code[10]; Group: Integer)
    begin
        if Fld = '' then
            exit;
        if Fld <> 'ALL' then begin
            Writer.Write(Row, By, Fld, Form, Group);
            exit;
        end;
        Writer.Write(Row, By, 'FLAG', Form, Group);
        Writer.Write(Row, By, 'STATUS', Form, Group);
        Writer.Write(Row, By, 'KIND', Form, Group);
        Writer.Write(Row, By, 'NUM', Form, Group);
        Writer.Write(Row, By, 'ENM', Form, Group);
    end;
}

table 50994 "NB SQZ Entry"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Open; Boolean) { }
        field(3; Positive; Boolean) { }
        field(5; Tag; Code[10]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(Sec; Open) { }
    }
}

page 50995 "NB SQZ Entry Card"
{
    PageType = Card;
    SourceTable = "NB SQZ Entry";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Entry No."; Rec."Entry No.") { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetOpen)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Open, true);
                end;
            }
            action(SetThree)
            {
                trigger OnAction()
                begin
                    Rec.SetRange("Entry No.", 3);
                end;
            }
            action(SetPositive)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Positive, true);
                end;
            }
        }
    }
}

codeunit 50998 "NB SQZ Entry Card Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Obs: Codeunit "NP Observer";

    [Test]
    procedure SQZ_entry_none_set_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('', '', '', '0', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=No');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_none_set_1()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('', '', '', '1', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=Yes');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '0', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_1()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '1', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=1');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_empty()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_no()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', 'No', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_1_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '1', '0', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_0_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '0', '0', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_empty_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '', '0', '', 'OPEN'));
        Obs.Expect('at', 'filter=No');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_0_1()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '0', '1', '', 'OPEN'));
        Obs.Expect('at', 'filter=1');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_0_then_invoke()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '0', '', 'INVOKE', 'OPEN'));
        Obs.Expect('at', 'filter=1');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_0_then_id()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '0', '', 'IDNEXT', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_0_then_first()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '0', '', 'FIRST', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_0_then_last()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '0', '', 'LAST', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_0_then_previous()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '0', '', 'PREVIOUS', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_0_then_goto()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '0', '', 'GOTO', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_0_then_value()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '0', '', 'VALUE', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_0_then_asinteger()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '0', '', 'ASINTEGER', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_0_then_valuewrite()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '0', '', 'VALUEWRITE', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_0_then_getid()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '0', '', 'GETID', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_0_then_repeat()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '0', '', 'REPEAT', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_0_then_ascending()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '0', '', 'ASCENDING', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_0_then_setcurrentkey()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '0', '', 'SETCURRENTKEY', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_set_0_then_reopen()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', '', '0', '', 'REOPEN', 'OPEN'));
        Obs.Expect('at', 'filter=');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_three_action_open_set_0()
    begin
        Obs.Discard();
        asserterror Steps('THREE', 'OPEN', '', '0', '', '', 'OPEN');
        Obs.Observe('at', GetLastErrorText());
        Obs.Expect('at', 'The TestPage is not open.');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_open_action_positive_set_0()
    begin
        Obs.Discard();
        asserterror Steps('OPEN', 'POSITIVE', '', '0', '', '', 'POSITIVE');
        Obs.Observe('at', GetLastErrorText());
        Obs.Expect('at', 'The TestPage is not open.');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_open_action_open_set_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', 'OPEN', '', '0', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_first_set_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', 'FIRST', '0', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_last_set_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', 'LAST', '0', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_previous_set_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', 'PREVIOUS', '0', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_goto_set_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', 'GOTO', '0', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_setvalue_set_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', 'SETVALUE', '0', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_asinteger_set_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', 'ASINTEGER', '0', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_setcurrentkey_set_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', 'SETCURRENTKEY', '0', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_ascending_set_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', 'ASCENDING', '0', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_id_set_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', 'ID', '0', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_tag_set_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', 'TAG', '0', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_value_set_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', 'VALUE', '0', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_getid_set_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', 'GETID', '0', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    [Test]
    procedure SQZ_entry_landed_getflag_set_0()
    begin
        Obs.Discard();
        Obs.Observe('at', Steps('OPEN', '', 'GETFLAG', '0', '', '', 'OPEN'));
        Obs.Expect('at', 'filter=0');
        Obs.Verify();
    end;

    /// <summary>Opens the Card on row 1 (Open is false), runs the actions and calls, and reads the filter of Fld.</summary>
    local procedure Steps(Landing: Code[10]; Later: Code[10]; Pre: Code[20]; First: Text; Second: Text; Next: Code[20]; Fld: Code[10]) Result: Text
    var
        P: TestPage "NB SQZ Entry Card";
    begin
        Seed();
        P.OpenView();
        Act(P, Landing);
        Act(P, Later);
        Call(P, Pre);
        if Fld = 'POSITIVE' then
            P.Filter.SetFilter(Positive, First)
        else
            P.Filter.SetFilter(Open, First);
        if Second <> '' then
            P.Filter.SetFilter(Open, Second);
        Call(P, Next);
        if Fld = 'POSITIVE' then
            Result := 'filter=' + P.Filter.GetFilter(Positive)
        else
            Result := 'filter=' + P.Filter.GetFilter(Open);
        P.Close();
    end;

    local procedure Act(var P: TestPage "NB SQZ Entry Card"; Which: Code[10])
    begin
        case Which of
            'OPEN':
                P.SetOpen.Invoke();
            'THREE':
                P.SetThree.Invoke();
            'POSITIVE':
                P.SetPositive.Invoke();
        end;
    end;

    local procedure Call(var P: TestPage "NB SQZ Entry Card"; Which: Code[20])
    begin
        case Which of
            'INVOKE':
                P.SetOpen.Invoke();
            'ID':
                P.Filter.SetFilter("Entry No.", '1..4');
            'IDNEXT':
                P.Filter.SetFilter("Entry No.", '2..4');
            'TAG':
                P.Filter.SetFilter(Tag, 'x');
            'FIRST':
                if P.First() then;
            'LAST':
                if P.Last() then;
            'PREVIOUS':
                if P.Previous() then;
            'GOTO':
                if P.GoToKey(1) then;
            'VALUE':
                if P."Entry No.".Value() = '' then;
            'SETVALUE':
                P."Entry No.".SetValue(2);
            'VALUEWRITE':
                P."Entry No.".Value('5');
            'ASINTEGER':
                if P."Entry No.".AsInteger() = 0 then;
            'GETID':
                if P.Filter.GetFilter("Entry No.") = 'x' then;
            'GETFLAG', 'REPEAT':
                if P.Filter.GetFilter(Open) = 'x' then;
            'ASCENDING':
                P.Filter.Ascending(false);
            'SETCURRENTKEY':
                P.Filter.SetCurrentKey(Open);
            'REOPEN':
                begin
                    P.Close();
                    P.OpenView();
                end;
        end;
    end;

    local procedure Seed()
    var
        Entry: Record "NB SQZ Entry";
        I: Integer;
    begin
        Entry.DeleteAll();
        for I := 1 to 3 do begin
            Entry.Init();
            Entry."Entry No." := I;
            Entry.Open := I = 2;
            Entry.Insert();
        end;
        Commit();
    end;
}
