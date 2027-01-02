// local object: probe shape of its own (an OnInit filter, by who sets it and what OnOpenPage does)
table 50983 "NB SQG Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Tag; Code[10]) { }
        field(3; Grp; Code[10]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 50984 "NB SQG Cfg"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[10]) { }
        field(2; OpenCase; Integer) { }
        field(3; InitGroup; Integer) { }
    }

    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

codeunit 50983 "NB SQG Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Value: Text)
    begin
        if Entries = '' then
            Entries := Value
        else
            Entries += ';' + Value;
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    procedure Seed(OpenCase: Integer; InitGroup: Integer)
    var
        Row: Record "NB SQG Row";
        Cfg: Record "NB SQG Cfg";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 6 do begin
            Row."No." := I;
            Row.Tag := CopyStr(CopyStr('ABCDEF', I, 1), 1, 10);
            Row.Grp := 'S';
            if I = 1 then
                Row.Grp := 'H';
            Row.Insert();
        end;
        Cfg.DeleteAll();
        Cfg.PK := '';
        Cfg.OpenCase := OpenCase;
        Cfg.InitGroup := InitGroup;
        Cfg.Insert();
    end;
}

page 50983 "NB SQG List"
{
    PageType = List;
    SourceTable = "NB SQG Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Control1)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    var
        Cfg: Record "NB SQG Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        Rec.FilterGroup(Cfg.InitGroup);
        Rec.SetRange(Grp, 'S');
        Rec.FilterGroup(0);
    end;

    trigger OnOpenPage()
    var
        Cfg: Record "NB SQG Cfg";
        Log: Codeunit "NB SQG Log";
    begin
        Log.Add('D:' + Rec.GetFilter(Grp) + '/' + Rec.GetFilters() + '/' + Format(Rec.HasFilter(), 0, 9) + '/' + Rec.GetView(false));
        Log.Add('P:' + Reads());
        if Cfg.Get('') then
            case Cfg.OpenCase of
                1:
                    Rec.SetRange(Grp, 'S');
                2:
                    Rec.SetFilter(Grp, 'S|X');
                3:
                    Rec.SetFilter(Tag, '<>C');
            end;
        Log.Add('O:' + Reads());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQG Log";
    begin
        Log.Add('C:' + Rec.Tag + ':' + Rec.GetFilter(Grp));
    end;

    local procedure Reads(): Text
    begin
        exit(Rec.GetFilter(Grp) + '/' + Rec.GetFilters() + '/' + Format(Rec.HasFilter(), 0, 9) + '/' + Rec.GetFilter(Tag));
    end;
}

page 50984 "NB SQG Card"
{
    PageType = Card;
    SourceTable = "NB SQG Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    var
        Cfg: Record "NB SQG Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        Rec.FilterGroup(Cfg.InitGroup);
        Rec.SetRange(Grp, 'S');
        Rec.FilterGroup(0);
    end;

    trigger OnOpenPage()
    var
        Cfg: Record "NB SQG Cfg";
        Log: Codeunit "NB SQG Log";
    begin
        Log.Add('D:' + Rec.GetFilter(Grp) + '/' + Rec.GetFilters() + '/' + Format(Rec.HasFilter(), 0, 9) + '/' + Rec.GetView(false));
        Log.Add('P:' + Reads());
        if Cfg.Get('') then
            case Cfg.OpenCase of
                1:
                    Rec.SetRange(Grp, 'S');
                2:
                    Rec.SetFilter(Grp, 'S|X');
                3:
                    Rec.SetFilter(Tag, '<>C');
            end;
        Log.Add('O:' + Reads());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQG Log";
    begin
        Log.Add('C:' + Rec.Tag + ':' + Rec.GetFilter(Grp));
    end;

    local procedure Reads(): Text
    begin
        exit(Rec.GetFilter(Grp) + '/' + Rec.GetFilters() + '/' + Format(Rec.HasFilter(), 0, 9) + '/' + Rec.GetFilter(Tag));
    end;
}

codeunit 50987 "NB SQG Init Filter Tests"
{
    Subtype = Test;

    [Test]
    procedure SQ_G_L_0_G0_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellL(false, 0, 0));
        Observer.Expect('cell', 'at=A|log=D://false/VERSION(1) SORTING(Field1);P://false/;O://false/;C:A:|tf=/|rows=ABCDEF|c=C:B:;C:C:;C:D:;C:E:;C:F:;C::');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_L_0_G0_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellL(true, 0, 0));
        Observer.Expect('cell', 'at=A|log=D://false/VERSION(1) SORTING(Field1);P://false/;O://false/;C:A:|tf=/|rows=ABCDEF|c=C:B:;C:C:;C:D:;C:E:;C:F:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_L_1_G0_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellL(false, 1, 0));
        Observer.Expect('cell', 'at=B|log=D://false/VERSION(1) SORTING(Field1);P://false/;O:S/Grp: S/true/;C:B:S|tf=S/|rows=BCDEF|c=C:C:S;C:D:S;C:E:S;C:F:S;C::S');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_L_1_G0_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellL(true, 1, 0));
        Observer.Expect('cell', 'at=B|log=D://false/VERSION(1) SORTING(Field1);P://false/;O:S/Grp: S/true/;C:B:S|tf=S/|rows=BCDEF|c=C:C:S;C:D:S;C:E:S;C:F:S');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_L_2_G0_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellL(false, 2, 0));
        Observer.Expect('cell', 'at=B|log=D://false/VERSION(1) SORTING(Field1);P://false/;O:S|X/Grp: S|X/true/;C:B:S|X|tf=S|X/|rows=BCDEF|c=C:C:S|X;C:D:S|X;C:E:S|X;C:F:S|X;C::S|X');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_L_2_G0_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellL(true, 2, 0));
        Observer.Expect('cell', 'at=B|log=D://false/VERSION(1) SORTING(Field1);P://false/;O:S|X/Grp: S|X/true/;C:B:S|X|tf=S|X/|rows=BCDEF|c=C:C:S|X;C:D:S|X;C:E:S|X;C:F:S|X');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_L_3_G0_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellL(false, 3, 0));
        Observer.Expect('cell', 'at=A|log=D://false/VERSION(1) SORTING(Field1);P://false/;O:/Tag: <>C/true/<>C;C:A:|tf=/<>C|rows=ABDEF|c=C:B:;C:D:;C:E:;C:F:;C::');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_L_3_G0_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellL(true, 3, 0));
        Observer.Expect('cell', 'at=A|log=D://false/VERSION(1) SORTING(Field1);P://false/;O:/Tag: <>C/true/<>C;C:A:|tf=/<>C|rows=ABDEF|c=C:B:;C:D:;C:E:;C:F:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_C_0_G0_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellC(false, 0, 0));
        Observer.Expect('cell', 'at=A|log=D://false/VERSION(1) SORTING(Field1);P://false/;O://false/;C:A:|tf=/|rows=ABCDEF|c=C:A:;C:B:;C:C:;C:D:;C:E:;C:F:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_C_0_G0_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellC(true, 0, 0));
        Observer.Expect('cell', 'at=A|log=D://false/VERSION(1) SORTING(Field1);P://false/;O://false/;C:A:|tf=/|rows=ABCDEF|c=C:A:;C:B:;C:C:;C:D:;C:E:;C:F:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_C_1_G0_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellC(false, 1, 0));
        Observer.Expect('cell', 'at=B|log=D://false/VERSION(1) SORTING(Field1);P://false/;O:S/Grp: S/true/;C:B:S|tf=S/|rows=BCDEF|c=C:B:S;C:C:S;C:D:S;C:E:S;C:F:S');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_C_1_G0_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellC(true, 1, 0));
        Observer.Expect('cell', 'at=B|log=D://false/VERSION(1) SORTING(Field1);P://false/;O:S/Grp: S/true/;C:B:S|tf=S/|rows=BCDEF|c=C:B:S;C:C:S;C:D:S;C:E:S;C:F:S');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_C_2_G0_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellC(false, 2, 0));
        Observer.Expect('cell', 'at=B|log=D://false/VERSION(1) SORTING(Field1);P://false/;O:S|X/Grp: S|X/true/;C:B:S|X|tf=S|X/|rows=BCDEF|c=C:B:S|X;C:C:S|X;C:D:S|X;C:E:S|X;C:F:S|X');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_C_2_G0_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellC(true, 2, 0));
        Observer.Expect('cell', 'at=B|log=D://false/VERSION(1) SORTING(Field1);P://false/;O:S|X/Grp: S|X/true/;C:B:S|X|tf=S|X/|rows=BCDEF|c=C:B:S|X;C:C:S|X;C:D:S|X;C:E:S|X;C:F:S|X');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_C_3_G0_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellC(false, 3, 0));
        Observer.Expect('cell', 'at=A|log=D://false/VERSION(1) SORTING(Field1);P://false/;O:/Tag: <>C/true/<>C;C:A:|tf=/<>C|rows=ABDEF|c=C:A:;C:B:;C:D:;C:E:;C:F:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_C_3_G0_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellC(true, 3, 0));
        Observer.Expect('cell', 'at=A|log=D://false/VERSION(1) SORTING(Field1);P://false/;O:/Tag: <>C/true/<>C;C:A:|tf=/<>C|rows=ABDEF|c=C:A:;C:B:;C:D:;C:E:;C:F:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_L_0_G2_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellL(false, 0, 2));
        Observer.Expect('cell', 'at=B|log=D://false/VERSION(1) SORTING(Field1);P://false/;O://false/;C:B:|tf=S/|rows=BCDEF|c=C:C:;C:D:;C:E:;C:F:;C::');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_L_0_G2_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellL(true, 0, 2));
        Observer.Expect('cell', 'at=B|log=D://false/VERSION(1) SORTING(Field1);P://false/;O://false/;C:B:|tf=S/|rows=BCDEF|c=C:C:;C:D:;C:E:;C:F:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_C_0_G2_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellC(false, 0, 2));
        Observer.Expect('cell', 'at=B|log=D://false/VERSION(1) SORTING(Field1);P://false/;O://false/;C:B:|tf=S/|rows=BCDEF|c=C:B:;C:C:;C:D:;C:E:;C:F:');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_G_C_0_G2_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', CellC(true, 0, 2));
        Observer.Expect('cell', 'at=B|log=D://false/VERSION(1) SORTING(Field1);P://false/;O://false/;C:B:|tf=S/|rows=BCDEF|c=C:B:;C:C:;C:D:;C:E:;C:F:');
        Observer.Verify();
    end;

    local procedure CellL(ViewMode: Boolean; OpenCase: Integer; InitGroup: Integer) Result: Text
    var
        P: TestPage "NB SQG List";
        Rows: Text;
    begin
        Log.Seed(OpenCase, InitGroup);
        Log.Take();
        if ViewMode then
            P.OpenView()
        else
            P.OpenEdit();
        Result := 'at=' + P.Tag.Value() + '|log=' + Log.Take();
        Result += '|tf=' + P.Filter.GetFilter(Grp) + '/' + P.Filter.GetFilter(Tag);
        if P.First() then
            repeat
                Rows += P.Tag.Value();
            until not P.Next();
        Result += '|rows=' + Rows + '|c=' + Log.Take();
        P.Close();
    end;

    local procedure CellC(ViewMode: Boolean; OpenCase: Integer; InitGroup: Integer) Result: Text
    var
        P: TestPage "NB SQG Card";
        Rows: Text;
    begin
        Log.Seed(OpenCase, InitGroup);
        Log.Take();
        if ViewMode then
            P.OpenView()
        else
            P.OpenEdit();
        Result := 'at=' + P.Tag.Value() + '|log=' + Log.Take();
        Result += '|tf=' + P.Filter.GetFilter(Grp) + '/' + P.Filter.GetFilter(Tag);
        if P.First() then
            repeat
                Rows += P.Tag.Value();
            until not P.Next();
        Result += '|rows=' + Rows + '|c=' + Log.Take();
        P.Close();
    end;

    var
        Observer: Codeunit "NP Observer";
        Log: Codeunit "NB SQG Log";
}
