// Cells of runner PR 11479 next to "a part reads its rows again after a host control's OnValidate": Update(true) (W),
// repeated CurrPage.Update calls, a temporary Card host and First() on a long list. The text is what the corpus
// tests measure (assumption host-validate-part-reads). _V = the validate turns the part visible. Served_Long_N_V_F
// fails on main and with this change in its Next() step (runner issue 12099).

table 79900 "NPR Head"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { } }
}

table 79901 "NPR Line"
{
    fields { field(1; Head; Code[20]) { } field(2; "Line No."; Integer) { } field(3; Kind; Code[10]) { } }
    keys { key(PK; Head, "Line No.") { } key(No; "Line No.") { } }
}

codeunit 79902 "NPR Log"
{
    SingleInstance = true;

    var
        All: Text;
        Show: Boolean;
        TurnInHost: Boolean;

    procedure Start(NewShow: Boolean)
    begin
        All := '';
        Show := NewShow;
        TurnInHost := false;
    end;

    procedure Add(S: Text)
    begin
        All += S + ';';
    end;

    procedure GetAll(): Text
    begin
        exit(All);
    end;

    procedure GetShow(): Boolean
    begin
        exit(Show);
    end;
}

page 79910 "NPR Part Full"
{
    PageType = ListPart;
    SourceTable = "NPR Line";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LineNo; Rec."Line No.") { }
                field(Kind; Rec.Kind) { }
            }
        }
    }

    var
        Log: Codeunit "NPR Log";

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        Log.Add('F' + Which + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Format(Rec."Line No."));
    end;

    procedure AskUpdate(Save: Boolean)
    begin
        CurrPage.Update(Save);
    end;

    procedure FilterAndUpdate()
    begin
        Rec.SetRange(Kind, 'Y');
        CurrPage.Update(false);
    end;
}

page 79911 "NPR Part Plain"
{
    PageType = ListPart;
    SourceTable = "NPR Line";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LineNo; Rec."Line No.") { }
                field(Kind; Rec.Kind) { }
            }
        }
    }

    var
        Log: Codeunit "NPR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Format(Rec."Line No."));
    end;

    procedure AskUpdate(Save: Boolean)
    begin
        CurrPage.Update(Save);
    end;

    procedure FilterAndUpdate()
    begin
        Rec.SetRange(Kind, 'Y');
        CurrPage.Update(false);
    end;
}

page 79940 "NPR Host Full"
{
    PageType = ListPlus;
    SourceTable = "NPR Head";

    layout
    {
        area(Content)
        {
            field(Ctl; Ctl) { trigger OnValidate() begin Step(Ctl); end; }
            part(Lines; "NPR Part Full") { SubPageLink = Head = field("No."); Visible = ShowLines; }
        }
    }

    var
        Log: Codeunit "NPR Log";
        Ctl: Text[30];
        ShowLines: Boolean;

    trigger OnOpenPage()
    begin
        ShowLines := Log.GetShow();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('hC');
    end;

    local procedure Step(What: Text)
    var
        I: Integer;
    begin
        Log.Add('v');
        if What.Contains('V') then
            ShowLines := true;
        if What.Contains('H') then
            ShowLines := false;
        if What.Contains('X') then
            CurrPage.Lines.Page.FilterAndUpdate();
        for I := 1 to StrLen(What) do
            case CopyStr(What, I, 1) of
                'U':
                    CurrPage.Lines.Page.AskUpdate(false);
                'W':
                    CurrPage.Lines.Page.AskUpdate(true);
            end;
        if What.Contains('T') then
            CurrPage.Update(false);
    end;
}

page 79941 "NPR Host Plain"
{
    PageType = ListPlus;
    SourceTable = "NPR Head";

    layout
    {
        area(Content)
        {
            field(Ctl; Ctl) { trigger OnValidate() begin Step(Ctl); end; }
            part(Lines; "NPR Part Plain") { SubPageLink = Head = field("No."); Visible = ShowLines; }
        }
    }

    var
        Log: Codeunit "NPR Log";
        Ctl: Text[30];
        ShowLines: Boolean;

    trigger OnOpenPage()
    begin
        ShowLines := Log.GetShow();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('hC');
    end;

    local procedure Step(What: Text)
    var
        I: Integer;
    begin
        Log.Add('v');
        if What.Contains('V') then
            ShowLines := true;
        if What.Contains('H') then
            ShowLines := false;
        if What.Contains('X') then
            CurrPage.Lines.Page.FilterAndUpdate();
        for I := 1 to StrLen(What) do
            case CopyStr(What, I, 1) of
                'U':
                    CurrPage.Lines.Page.AskUpdate(false);
                'W':
                    CurrPage.Lines.Page.AskUpdate(true);
            end;
        if What.Contains('T') then
            CurrPage.Update(false);
    end;
}

page 79966 "NPR Host TmpCard"
{
    PageType = Card;
    SourceTable = "NPR Head";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(Ctl; Ctl) { trigger OnValidate() begin Step(Ctl); end; }
            part(Lines; "NPR Part Full") { SubPageLink = Head = field("No."); Visible = ShowLines; }
        }
    }

    var
        Log: Codeunit "NPR Log";
        Ctl: Text[30];
        ShowLines: Boolean;

    trigger OnOpenPage()
    begin
        Rec."No." := 'A';
        Rec.Insert();
        ShowLines := Log.GetShow();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('hC');
    end;

    local procedure Step(What: Text)
    var
        I: Integer;
    begin
        Log.Add('v');
        if What.Contains('V') then
            ShowLines := true;
        if What.Contains('H') then
            ShowLines := false;
        if What.Contains('X') then
            CurrPage.Lines.Page.FilterAndUpdate();
        for I := 1 to StrLen(What) do
            case CopyStr(What, I, 1) of
                'U':
                    CurrPage.Lines.Page.AskUpdate(false);
                'W':
                    CurrPage.Lines.Page.AskUpdate(true);
            end;
        if What.Contains('T') then
            CurrPage.Update(false);
    end;
}

codeunit 79993 "NPR Served Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NPR Log";
        Wanted: Text[30];

    local procedure Seed(Rows: Integer; Show: Boolean)
    var
        Head: Record "NPR Head";
        Line: Record "NPR Line";
        I: Integer;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'A';
        Head.Insert();
        for I := 1 to Rows do begin
            Line.Head := 'A';
            Line."Line No." := I;
            Line.Kind := 'X';
            if I in [2, 3] then
                Line.Kind := 'Y';
            Line.Insert();
        end;
        Log.Start(Show);
    end;

    [Test]
    procedure Served_Full_W()
    var
        Host: TestPage "NPR Host Full";
    begin
        Seed(4, true);
        Host.OpenEdit();
        Log.Add('|');
        Host.Ctl.SetValue('W');
        Log.Add('|');
        Log.Add(Host.Lines.LineNo.Value());
        Log.Add(Format(Host.Lines.Next(), 0, 9));
        Log.Add(Host.Lines.LineNo.Value());
        Host.Close();
        if Log.GetAll() <> 'hC;F=><1;R1;N1;R2;N1;R3;N1;R4;N0;R1;N0;F=1;R1;C1;|;v;F=>1;R1;N1;R2;N1;R3;N1;R4;N0;R1;N0;F=1;R1;C1;|;1;R2;F=2;R2;C2;true;2;' then
            Error('OBS %1', Log.GetAll());
    end;

    [Test]
    procedure Served_Full_UU()
    var
        Host: TestPage "NPR Host Full";
    begin
        Seed(4, true);
        Host.OpenEdit();
        Log.Add('|');
        Host.Ctl.SetValue('UU');
        Log.Add('|');
        Log.Add(Host.Lines.LineNo.Value());
        Log.Add(Format(Host.Lines.Next(), 0, 9));
        Log.Add(Host.Lines.LineNo.Value());
        Host.Close();
        if Log.GetAll() <> 'hC;F=><1;R1;N1;R2;N1;R3;N1;R4;N0;R1;N0;F=1;R1;C1;|;v;F=>1;R1;N1;R2;N1;R3;N1;R4;N0;R1;N0;F=1;R1;C1;|;1;R2;F=2;R2;C2;true;2;' then
            Error('OBS %1', Log.GetAll());
    end;

    [Test]
    procedure Served_Full_WU()
    var
        Host: TestPage "NPR Host Full";
    begin
        Seed(4, true);
        Host.OpenEdit();
        Log.Add('|');
        Host.Ctl.SetValue('WU');
        Log.Add('|');
        Log.Add(Host.Lines.LineNo.Value());
        Log.Add(Format(Host.Lines.Next(), 0, 9));
        Log.Add(Host.Lines.LineNo.Value());
        Host.Close();
        if Log.GetAll() <> 'hC;F=><1;R1;N1;R2;N1;R3;N1;R4;N0;R1;N0;F=1;R1;C1;|;v;F=>1;R1;N1;R2;N1;R3;N1;R4;N0;R1;N0;F=1;R1;C1;|;1;R2;F=2;R2;C2;true;2;' then
            Error('OBS %1', Log.GetAll());
    end;

    [Test]
    procedure Served_Full_UUU()
    var
        Host: TestPage "NPR Host Full";
    begin
        Seed(4, true);
        Host.OpenEdit();
        Log.Add('|');
        Host.Ctl.SetValue('UUU');
        Log.Add('|');
        Log.Add(Host.Lines.LineNo.Value());
        Log.Add(Format(Host.Lines.Next(), 0, 9));
        Log.Add(Host.Lines.LineNo.Value());
        Host.Close();
        if Log.GetAll() <> 'hC;F=><1;R1;N1;R2;N1;R3;N1;R4;N0;R1;N0;F=1;R1;C1;|;v;F=>1;R1;N1;R2;N1;R3;N1;R4;N0;R1;N0;F=1;R1;C1;|;1;R2;F=2;R2;C2;true;2;' then
            Error('OBS %1', Log.GetAll());
    end;

    [Test]
    procedure Served_Plain_W()
    var
        Host: TestPage "NPR Host Plain";
    begin
        Seed(4, true);
        Host.OpenEdit();
        Log.Add('|');
        Host.Ctl.SetValue('W');
        Log.Add('|');
        Log.Add(Host.Lines.LineNo.Value());
        Log.Add(Format(Host.Lines.Next(), 0, 9));
        Log.Add(Host.Lines.LineNo.Value());
        Host.Close();
        if Log.GetAll() <> 'hC;R1;R2;R3;R4;R1;R1;C1;|;v;R1;R2;R3;R4;R1;R1;C1;|;1;R2;R2;C2;true;2;' then
            Error('OBS %1', Log.GetAll());
    end;

    [Test]
    procedure Served_Plain_UU()
    var
        Host: TestPage "NPR Host Plain";
    begin
        Seed(4, true);
        Host.OpenEdit();
        Log.Add('|');
        Host.Ctl.SetValue('UU');
        Log.Add('|');
        Log.Add(Host.Lines.LineNo.Value());
        Log.Add(Format(Host.Lines.Next(), 0, 9));
        Log.Add(Host.Lines.LineNo.Value());
        Host.Close();
        if Log.GetAll() <> 'hC;R1;R2;R3;R4;R1;R1;C1;|;v;R1;R2;R3;R4;R1;R1;C1;|;1;R2;R2;C2;true;2;' then
            Error('OBS %1', Log.GetAll());
    end;

    [Test]
    procedure Served_Plain_WU()
    var
        Host: TestPage "NPR Host Plain";
    begin
        Seed(4, true);
        Host.OpenEdit();
        Log.Add('|');
        Host.Ctl.SetValue('WU');
        Log.Add('|');
        Log.Add(Host.Lines.LineNo.Value());
        Log.Add(Format(Host.Lines.Next(), 0, 9));
        Log.Add(Host.Lines.LineNo.Value());
        Host.Close();
        if Log.GetAll() <> 'hC;R1;R2;R3;R4;R1;R1;C1;|;v;R1;R2;R3;R4;R1;R1;C1;|;1;R2;R2;C2;true;2;' then
            Error('OBS %1', Log.GetAll());
    end;

    [Test]
    procedure Served_Plain_UUU()
    var
        Host: TestPage "NPR Host Plain";
    begin
        Seed(4, true);
        Host.OpenEdit();
        Log.Add('|');
        Host.Ctl.SetValue('UUU');
        Log.Add('|');
        Log.Add(Host.Lines.LineNo.Value());
        Log.Add(Format(Host.Lines.Next(), 0, 9));
        Log.Add(Host.Lines.LineNo.Value());
        Host.Close();
        if Log.GetAll() <> 'hC;R1;R2;R3;R4;R1;R1;C1;|;v;R1;R2;R3;R4;R1;R1;C1;|;1;R2;R2;C2;true;2;' then
            Error('OBS %1', Log.GetAll());
    end;

    [Test]
    procedure Served_TmpCard_V()
    var
        Host: TestPage "NPR Host TmpCard";
    begin
        Seed(4, false);
        Host.OpenEdit();
        Log.Add('|');
        Host.Ctl.SetValue('V');
        Log.Add('|');
        Log.Add(Host.Lines.LineNo.Value());
        Log.Add(Format(Host.Lines.Next(), 0, 9));
        Log.Add(Host.Lines.LineNo.Value());
        Host.Close();
        if Log.GetAll() <> 'hC;F=><1;R1;N1;R2;N1;R3;N1;R4;N0;R1;N0;F=1;R1;C1;|;v;F=><1;R1;N1;R2;N1;R3;N1;R4;N0;R1;N0;F=1;R1;C1;|;1;R2;F=2;R2;C2;true;2;' then
            Error('OBS %1', Log.GetAll());
    end;

    [Test]
    procedure Served_TmpCard_U()
    var
        Host: TestPage "NPR Host TmpCard";
    begin
        Seed(4, true);
        Host.OpenEdit();
        Log.Add('|');
        Host.Ctl.SetValue('U');
        Log.Add('|');
        Log.Add(Host.Lines.LineNo.Value());
        Log.Add(Format(Host.Lines.Next(), 0, 9));
        Log.Add(Host.Lines.LineNo.Value());
        Host.Close();
        if Log.GetAll() <> 'hC;F=><1;R1;N1;R2;N1;R3;N1;R4;N0;R1;N0;F=1;R1;C1;|;v;F=>1;R1;N1;R2;N1;R3;N1;R4;N0;R1;N0;F=1;R1;C1;|;1;R2;F=2;R2;C2;true;2;' then
            Error('OBS %1', Log.GetAll());
    end;

    [Test]
    procedure Served_Long_N_V_F()
    var
        Host: TestPage "NPR Host Full";
    begin
        Seed(45, false);
        Host.OpenEdit();
        Log.Add('|');
        while Host.Lines.Next() do;
        Log.Add('|');
        Host.Ctl.SetValue('V');
        Log.Add('|');
        Log.Add(Format(Host.Lines.First(), 0, 9));
        Log.Add(Host.Lines.LineNo.Value());
        Host.Close();
        if Log.GetAll() <> 'hC;F=><1;R1;N1;R2;N1;R3;N1;R4;N1;R5;N1;R6;N1;R7;N1;R8;N1;R9;N1;R10;N1;R11;N1;R12;N1;R13;N1;R14;N1;R15;N1;R16;N1;R17;N1;R18;N1;R19;N1;R20;R1;N0;F=1;R1;C1;|;R2;F=2;R2;C2;R3;F=3;R3;C3;R4;F=4;R4;C4;R5;F=5' +
            ';R5;C5;R6;F=6;R6;C6;R7;F=7;R7;C7;R8;F=8;R8;C8;R9;F=9;R9;C9;R10;F=10;R10;C10;R11;F=11;R11;C11;R12;F=12;R12;C12;R13;F=13;R13;C13;R14;F=14;R14;C14;R15;F=15;R15;C15;R16;F=16;R16;C16;R17;F=17;R17;C17;R18;F' +
            '=18;R18;C18;R19;F=19;R19;C19;R20;N1;R21;N1;R22;N1;R23;N1;R24;N1;R25;N1;R26;N1;R27;N1;R28;N1;R29;N1;R30;N1;R31;N1;R32;N1;R33;N1;R34;N1;R35;N1;R36;N1;R37;N1;R38;N1;R39;N1;R40;R20;F=20;R20;C20;R21;F=21;R' +
            '21;C21;R22;F=22;R22;C22;R23;F=23;R23;C23;R24;F=24;R24;C24;R25;F=25;R25;C25;R26;F=26;R26;C26;R27;F=27;R27;C27;R28;F=28;R28;C28;R29;F=29;R29;C29;R30;F=30;R30;C30;R31;F=31;R31;C31;R32;F=32;R32;C32;R33;F=' +
            '33;R33;C33;R34;F=34;R34;C34;R35;F=35;R35;C35;R36;F=36;R36;C36;R37;F=37;R37;C37;R38;F=38;R38;C38;R39;F=39;R39;C39;R40;N1;R41;N1;R42;N1;R43;N1;R44;N1;R45;N0;R40;F=40;R40;C40;R41;F=41;R41;C41;R42;F=42;R4' +
            '2;C42;R43;F=43;R43;C43;R44;F=44;R44;C44;R45;F=45;R45;C45;|;v;F=><45;R45;N0;N-1;R44;N-1;R43;N-1;R42;N-1;R41;N-1;R40;N-1;R39;N-1;R38;N-1;R37;N-1;R36;N-1;R35;N-1;R34;N-1;R33;N-1;R32;N-1;R31;N-1;R30;N-1;R' +
            '29;N-1;R28;N-1;R27;N-1;R26;N-1;R25;R45;F=45;R45;C45;|;R25;N-1;R24;N-1;R23;N-1;R22;N-1;R21;N-1;R20;N-1;R19;N-1;R18;N-1;R17;N-1;R16;N-1;R15;N-1;R14;N-1;R13;N-1;R12;N-1;R11;N-1;R10;N-1;R9;N-1;R8;N-1;R7;N' +
            '-1;R6;N-1;R5;N-1;R4;N-1;R3;N-1;R2;N-1;R1;N0;F=1;R1;C1;true;1;' then
            Error('OBS %1', Log.GetAll());
    end;
}
