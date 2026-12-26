table 78975 "NBZ Row"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Descr; Text[30]) { }
    }
    keys { key(PK; "Code") { } }
}

codeunit 78975 "NBZ Log"
{
    SingleInstance = true;
    var
        T: Text;

    procedure Reset()
    begin
        T := '';
    end;

    procedure Add(S: Text)
    begin
        T += S + ';';
    end;

    procedure Get(): Text
    begin
        exit(T);
    end;
}

page 78980 "NBZ List"
{
    PageType = List;
    SourceTable = "NBZ Row";
    layout
    {
        area(Content)
        {
            repeater(R)
            {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            }
        }
    }
}

page 78981 "NBZ Card"
{
    PageType = Card;
    SourceTable = "NBZ Row";
    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
        }
    }
}

page 78982 "NBZ XList"
{
    PageType = List;
    SourceTable = "NBZ Row";
    layout
    {
        area(Content)
        {
            repeater(R)
            {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            }
        }
    }
}

page 78983 "NBZ XCard"
{
    PageType = Card;
    SourceTable = "NBZ Row";
    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
        }
    }
}

page 78984 "NBZ RList"
{
    PageType = List;
    SourceTable = "NBZ Row";
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(R)
            {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            }
        }
    }
}

page 78985 "NBZ RCard"
{
    PageType = Card;
    SourceTable = "NBZ Row";
    Editable = false;
    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
        }
    }
}

page 78986 "NBZ NList"
{
    PageType = List;
    SourceTable = "NBZ Row";
    InsertAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(R)
            {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            }
        }
    }
}

page 78987 "NBZ NCard"
{
    PageType = Card;
    SourceTable = "NBZ Row";
    InsertAllowed = false;
    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
        }
    }
}

page 78988 "NBZ TCard"
{
    PageType = Card;
    SourceTable = "NBZ Row";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
        }
    }
}

page 78989 "NBZ Part"
{
    PageType = CardPart;
    SourceTable = "NBZ Row";
    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
        }
    }
}

page 78990 "NBZ TPart"
{
    PageType = CardPart;
    SourceTable = "NBZ Row";
    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
        }
    }
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NBZ Log";
    begin
        Log.Add('PG:' + Rec."Code" + '/' + Rec.Descr);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NBZ Log";
    begin
        Log.Add('PC:' + Rec."Code" + '/' + Rec.Descr);
    end;
}

page 78991 "NBZ PartCard"
{
    PageType = Card;
    SourceTable = "NBZ Row";
    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Sub; "NBZ Part") { ApplicationArea = All; }
        }
    }
}

page 78992 "NBZ TPartCard"
{
    PageType = Card;
    SourceTable = "NBZ Row";
    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Sub; "NBZ TPart") { ApplicationArea = All; }
        }
    }
}

pageextension 78980 "NBZ XList Ext" extends "NBZ XList"
{
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NBZ Log";
    begin
        Log.Add('XG:' + Rec."Code" + '/' + Rec.Descr);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NBZ Log";
    begin
        Log.Add('XC:' + Rec."Code" + '/' + Rec.Descr);
    end;
}

pageextension 78981 "NBZ XCard Ext" extends "NBZ XCard"
{
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NBZ Log";
    begin
        Log.Add('XG:' + Rec."Code" + '/' + Rec.Descr);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NBZ Log";
    begin
        Log.Add('XC:' + Rec."Code" + '/' + Rec.Descr);
    end;
}

codeunit 78976 "NBZ Key Miss"
{
    Subtype = Test;

    local procedure Setup(Codes: Text)
    var
        Row: Record "NBZ Row";
        C: Text;
    begin
        Row.DeleteAll();
        foreach C in Codes.Split(',') do
            if C <> '' then begin
                Row."Code" := CopyStr(C, 1, 10);
                Row.Descr := CopyStr(LowerCase(C), 1, 30);
                Row.Insert();
            end;
        Commit();
        ClearLastError();
    end;

    local procedure Seen(Code: Text; Descr: Text; Expected: Text)
    var
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
        Keys: Text;
        Got: Text;
    begin
        if Row.FindSet() then
            repeat
                Keys += Row."Code" + ',';
            until Row.Next() = 0;
        Got := StrSubstNo('OBS|%1|%2|cur=%3/%4|log=%5|rows=%6', GetLastErrorText(), GetLastErrorCode(), Code, Descr, Log.Get(), Keys);
        if Got <> Expected then
            Error('%1', Got);
    end;

    [Test]
    procedure XCard_Key()
    var
        P: TestPage "NBZ XCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C');
        P.OpenEdit();
        P.GoToKey('B');
        Log.Reset();
        asserterror
        begin
            P.GoToKey('ZZ');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=XG:A/a;XC:A/a;XG:B/b;XC:B/b;XG:C/c;XC:C/c;XG:A/a;XC:A/a;XG:B/b;XC:B/b;|rows=A,B,C,');
    end;

    [Test]
    procedure XCard_Rec()
    var
        P: TestPage "NBZ XCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C');
        P.OpenEdit();
        P.GoToKey('B');
        Log.Reset();
        asserterror
        begin
            Row."Code" := 'ZZ';
            P.GoToRecord(Row);
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=XG:A/a;XC:A/a;XG:B/b;XC:B/b;XG:C/c;XC:C/c;XG:A/a;XC:A/a;XG:B/b;XC:B/b;|rows=A,B,C,');
    end;

    [Test]
    procedure XCard_Key_FirstRow()
    var
        P: TestPage "NBZ XCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C');
        P.OpenEdit();
        Log.Reset();
        asserterror
        begin
            P.GoToKey('ZZ');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=A/a|log=XG:A/a;XC:A/a;XG:B/b;XC:B/b;XG:C/c;XC:C/c;XG:A/a;XC:A/a;|rows=A,B,C,');
    end;

    [Test]
    procedure XCard_Key_View()
    var
        P: TestPage "NBZ XCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C');
        P.OpenView();
        P.GoToKey('B');
        Log.Reset();
        asserterror
        begin
            P.GoToKey('ZZ');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=XG:A/a;XC:A/a;XG:B/b;XC:B/b;XG:C/c;XC:C/c;XG:A/a;XC:A/a;XG:B/b;XC:B/b;|rows=A,B,C,');
    end;

    [Test]
    procedure TCard_Key()
    var
        P: TestPage "NBZ TCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('');
        P.OpenEdit();
        Log.Reset();
        asserterror
        begin
            P.GoToKey('ZZ');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/|log=|rows=');
    end;

    [Test]
    procedure TCard_New_Key()
    var
        P: TestPage "NBZ TCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('');
        P.OpenNew();
        P."Code".SetValue('N');
        Log.Reset();
        asserterror
        begin
            P.GoToKey('ZZ');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=N/|log=|rows=');
    end;

    [Test]
    procedure New_Code_Key()
    var
        P: TestPage "NBZ Card";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B');
        P.OpenNew();
        P."Code".SetValue('N');
        Log.Reset();
        asserterror
        begin
            P.GoToKey('ZZ');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=N/|log=|rows=A,B,');
    end;

    [Test]
    procedure TPartCard_Key()
    var
        P: TestPage "NBZ TPartCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C');
        P.OpenEdit();
        P.GoToKey('B');
        Log.Reset();
        asserterror
        begin
            P.GoToKey('ZZ');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=|rows=A,B,C,');
    end;

    [Test]
    procedure PartCard_Key()
    var
        P: TestPage "NBZ PartCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C');
        P.OpenEdit();
        P.GoToKey('B');
        Log.Reset();
        asserterror
        begin
            P.GoToKey('ZZ');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=|rows=A,B,C,');
    end;

    [Test]
    procedure TCard_Rec()
    var
        P: TestPage "NBZ TCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('');
        P.OpenEdit();
        Log.Reset();
        asserterror
        begin
            Row."Code" := 'ZZ';
            P.GoToRecord(Row);
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/|log=|rows=');
    end;

    [Test]
    procedure TCard_New_Rec()
    var
        P: TestPage "NBZ TCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('');
        P.OpenNew();
        P."Code".SetValue('N');
        Log.Reset();
        asserterror
        begin
            Row."Code" := 'ZZ';
            P.GoToRecord(Row);
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=N/|log=|rows=');
    end;

    [Test]
    procedure New_Code_Rec()
    var
        P: TestPage "NBZ Card";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B');
        P.OpenNew();
        P."Code".SetValue('N');
        Log.Reset();
        asserterror
        begin
            Row."Code" := 'ZZ';
            P.GoToRecord(Row);
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=N/|log=|rows=A,B,');
    end;

    [Test]
    procedure TPartCard_Rec()
    var
        P: TestPage "NBZ TPartCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C');
        P.OpenEdit();
        P.GoToKey('B');
        Log.Reset();
        asserterror
        begin
            Row."Code" := 'ZZ';
            P.GoToRecord(Row);
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=|rows=A,B,C,');
    end;

    [Test]
    procedure PartCard_Rec()
    var
        P: TestPage "NBZ PartCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C');
        P.OpenEdit();
        P.GoToKey('B');
        Log.Reset();
        asserterror
        begin
            Row."Code" := 'ZZ';
            P.GoToRecord(Row);
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=|rows=A,B,C,');
    end;

    [Test]
    procedure New_Descr_Key()
    var
        P: TestPage "NBZ Card";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B');
        P.OpenNew();
        P.Descr.SetValue('typed');
        Log.Reset();
        asserterror
        begin
            P.GoToKey('ZZ');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/typed|log=|rows=A,B,');
    end;

    [Test]
    procedure NoRows_Key()
    var
        P: TestPage "NBZ Card";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('');
        P.OpenEdit();
        Log.Reset();
        asserterror
        begin
            P.GoToKey('ZZ');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/|log=|rows=');
    end;
}

// Their own codeunit: both are refused, and a refused test flags the tests that run after it.
codeunit 78979 "NBZ Key Miss New Empty"
{
    Subtype = Test;

    local procedure Setup(Codes: Text)
    var
        Row: Record "NBZ Row";
        C: Text;
    begin
        Row.DeleteAll();
        foreach C in Codes.Split(',') do
            if C <> '' then begin
                Row."Code" := CopyStr(C, 1, 10);
                Row.Descr := CopyStr(LowerCase(C), 1, 30);
                Row.Insert();
            end;
        Commit();
        ClearLastError();
    end;

    local procedure Seen(Code: Text; Descr: Text; Expected: Text)
    var
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
        Keys: Text;
        Got: Text;
    begin
        if Row.FindSet() then
            repeat
                Keys += Row."Code" + ',';
            until Row.Next() = 0;
        Got := StrSubstNo('OBS|%1|%2|cur=%3/%4|log=%5|rows=%6', GetLastErrorText(), GetLastErrorCode(), Code, Descr, Log.Get(), Keys);
        if Got <> Expected then
            Error('%1', Got);
    end;

    [Test]
    procedure New_Empty_Key()
    var
        P: TestPage "NBZ Card";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B');
        P.OpenNew();
        Log.Reset();
        asserterror
        begin
            P.GoToKey('ZZ');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=|rows=A,B,');
    end;

    [Test]
    procedure New_Empty_Rec()
    var
        P: TestPage "NBZ Card";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B');
        P.OpenNew();
        Log.Reset();
        asserterror
        begin
            Row."Code" := 'ZZ';
            P.GoToRecord(Row);
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=|rows=A,B,');
    end;
}

codeunit 78977 "NBZ Find Ext Ren"
{
    Subtype = Test;

    local procedure Setup(Codes: Text)
    var
        Row: Record "NBZ Row";
        C: Text;
    begin
        Row.DeleteAll();
        foreach C in Codes.Split(',') do
            if C <> '' then begin
                Row."Code" := CopyStr(C, 1, 10);
                Row.Descr := CopyStr(LowerCase(C), 1, 30);
                Row.Insert();
            end;
        Commit();
        ClearLastError();
    end;

    local procedure Seen(Code: Text; Descr: Text; Expected: Text)
    var
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
        Keys: Text;
        Got: Text;
    begin
        if Row.FindSet() then
            repeat
                Keys += Row."Code" + ',';
            until Row.Next() = 0;
        Got := StrSubstNo('OBS|%1|%2|cur=%3/%4|log=%5|rows=%6', GetLastErrorText(), GetLastErrorCode(), Code, Descr, Log.Get(), Keys);
        if Got <> Expected then
            Error('%1', Got);
    end;

    [Test]
    procedure Ext_LV_First()
    var
        P: TestPage "NBZ XList";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenView();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=D/d|log=XG:A/a;XG:A/a;XC:A/a;XG:A/a;XC:A/a;XG:A/a;XC:A/a;XG:C/c;XG:C/c;XC:C/c;XG:D/d;XG:D/d;XC:D/d;XG:A/a;XG:A/a;XC:A/a;XG:C/c;XG:C/c;XC:C/c;XG:D/d;XG:D/d;XC:D/d;|rows=A,C,D,');
    end;

    [Test]
    procedure Ext_LE_First()
    var
        P: TestPage "NBZ XList";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/|log=XG:A/a;XG:A/a;XC:A/a;XG:A/a;XC:A/a;XG:A/a;XC:A/a;XG:C/c;XG:C/c;XC:C/c;XG:D/d;XG:D/d;XC:D/d;XC:/;XG:A/a;XG:A/a;XC:A/a;XG:C/c;XG:C/c;XC:C/c;XG:D/d;XG:D/d;XC:D/d;XC:/;|rows=A,C,D,');
    end;

    [Test]
    procedure Ext_CE_First()
    var
        P: TestPage "NBZ XCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=D/d|log=XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;|rows=A,C,D,');
    end;

    [Test]
    procedure Ren_LV_First()
    var
        P: TestPage "NBZ List";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenView();
        P.GoToKey('B');
        Row.Get('B');
        Row.Rename('X');
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=|rows=A,C,D,X,');
    end;

    [Test]
    procedure Ren_LE_First()
    var
        P: TestPage "NBZ List";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Rename('X');
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/|log=|rows=A,C,D,X,');
    end;

    [Test]
    procedure Ren_CV_First()
    var
        P: TestPage "NBZ Card";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenView();
        P.GoToKey('B');
        Row.Get('B');
        Row.Rename('X');
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=X/b|log=|rows=A,C,D,X,');
    end;

    [Test]
    procedure Ext_LV_Next()
    var
        P: TestPage "NBZ XList";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenView();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=A/a|log=XG:C/c;XG:C/c;XC:C/c;XG:D/d;XG:D/d;XC:D/d;XG:D/d;XC:D/d;XG:A/a;XG:A/a;XC:A/a;|rows=A,C,D,');
    end;

    [Test]
    procedure Ext_LE_Next()
    var
        P: TestPage "NBZ XList";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=A/a|log=XG:C/c;XG:C/c;XC:C/c;XG:D/d;XG:D/d;XC:D/d;XC:/;XG:A/a;XG:A/a;XC:A/a;|rows=A,C,D,');
    end;

    [Test]
    procedure Ext_CE_Next()
    var
        P: TestPage "NBZ XCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=D/d|log=XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;|rows=A,C,D,');
    end;

    [Test]
    procedure Ren_LV_Next()
    var
        P: TestPage "NBZ List";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenView();
        P.GoToKey('B');
        Row.Get('B');
        Row.Rename('X');
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=|rows=A,C,D,X,');
    end;

    [Test]
    procedure Ren_LE_Next()
    var
        P: TestPage "NBZ List";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Rename('X');
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/|log=|rows=A,C,D,X,');
    end;

    [Test]
    procedure Ren_CV_Next()
    var
        P: TestPage "NBZ Card";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenView();
        P.GoToKey('B');
        Row.Get('B');
        Row.Rename('X');
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=X/b|log=|rows=A,C,D,X,');
    end;

    [Test]
    procedure Ext_LV_Prev()
    var
        P: TestPage "NBZ XList";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenView();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=A/a|log=XG:A/a;XG:A/a;XC:A/a;XG:A/a;XC:A/a;XG:A/a;XC:A/a;|rows=A,C,D,');
    end;

    [Test]
    procedure Ext_LE_Prev()
    var
        P: TestPage "NBZ XList";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=A/a|log=XG:A/a;XG:A/a;XC:A/a;XG:A/a;XC:A/a;XG:A/a;XC:A/a;|rows=A,C,D,');
    end;

    [Test]
    procedure Ext_CE_Prev()
    var
        P: TestPage "NBZ XCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=D/d|log=XG:A/a;XC:A/a;XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;|rows=A,C,D,');
    end;

    [Test]
    procedure Ren_LV_Prev()
    var
        P: TestPage "NBZ List";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenView();
        P.GoToKey('B');
        Row.Get('B');
        Row.Rename('X');
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=|rows=A,C,D,X,');
    end;

    [Test]
    procedure Ren_LE_Prev()
    var
        P: TestPage "NBZ List";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Rename('X');
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=|rows=A,C,D,X,');
    end;

    [Test]
    procedure Ren_CV_Prev()
    var
        P: TestPage "NBZ Card";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenView();
        P.GoToKey('B');
        Row.Get('B');
        Row.Rename('X');
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=X/b|log=|rows=A,C,D,X,');
    end;
}

codeunit 78978 "NBZ Find Props"
{
    Subtype = Test;

    local procedure Setup(Codes: Text)
    var
        Row: Record "NBZ Row";
        C: Text;
    begin
        Row.DeleteAll();
        foreach C in Codes.Split(',') do
            if C <> '' then begin
                Row."Code" := CopyStr(C, 1, 10);
                Row.Descr := CopyStr(LowerCase(C), 1, 30);
                Row.Insert();
            end;
        Commit();
        ClearLastError();
    end;

    local procedure Seen(Code: Text; Descr: Text; Expected: Text)
    var
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
        Keys: Text;
        Got: Text;
    begin
        if Row.FindSet() then
            repeat
                Keys += Row."Code" + ',';
            until Row.Next() = 0;
        Got := StrSubstNo('OBS|%1|%2|cur=%3/%4|log=%5|rows=%6', GetLastErrorText(), GetLastErrorCode(), Code, Descr, Log.Get(), Keys);
        if Got <> Expected then
            Error('%1', Got);
    end;

    [Test]
    procedure RL_First()
    var
        P: TestPage "NBZ RList";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=|rows=A,C,D,');
    end;

    [Test]
    procedure RC_First()
    var
        P: TestPage "NBZ RCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=D/d|log=|rows=A,C,D,');
    end;

    [Test]
    procedure NL_First()
    var
        P: TestPage "NBZ NList";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=|rows=A,C,D,');
    end;

    [Test]
    procedure NC_First()
    var
        P: TestPage "NBZ NCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=D/d|log=|rows=A,C,D,');
    end;

    [Test]
    procedure RL_Next()
    var
        P: TestPage "NBZ RList";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=|rows=A,C,D,');
    end;

    [Test]
    procedure RC_Next()
    var
        P: TestPage "NBZ RCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=D/d|log=|rows=A,C,D,');
    end;

    [Test]
    procedure NL_Next()
    var
        P: TestPage "NBZ NList";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=|rows=A,C,D,');
    end;

    [Test]
    procedure NC_Next()
    var
        P: TestPage "NBZ NCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindNextField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=D/d|log=|rows=A,C,D,');
    end;

    [Test]
    procedure RL_Prev()
    var
        P: TestPage "NBZ RList";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=|rows=A,C,D,');
    end;

    [Test]
    procedure RC_Prev()
    var
        P: TestPage "NBZ RCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=D/d|log=|rows=A,C,D,');
    end;

    [Test]
    procedure NL_Prev()
    var
        P: TestPage "NBZ NList";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=B/b|log=|rows=A,C,D,');
    end;

    [Test]
    procedure NC_Prev()
    var
        P: TestPage "NBZ NCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A,B,C,D');
        P.OpenEdit();
        P.GoToKey('B');
        Row.Get('B');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindPreviousField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=D/d|log=|rows=A,C,D,');
    end;

    [Test]
    procedure None_LV_First()
    var
        P: TestPage "NBZ XList";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A');
        P.OpenView();
        P.GoToKey('A');
        Row.Get('A');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=A/a|log=|rows=');
    end;

    [Test]
    procedure None_LE_First()
    var
        P: TestPage "NBZ XList";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A');
        P.OpenEdit();
        P.GoToKey('A');
        Row.Get('A');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/|log=XC:/;XC:/;XC:/;|rows=');
    end;

    [Test]
    procedure None_CE_First()
    var
        P: TestPage "NBZ XCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A');
        P.OpenEdit();
        P.GoToKey('A');
        Row.Get('A');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/|log=XC:/;XC:/;|rows=');
    end;

    [Test]
    procedure None_RL_First()
    var
        P: TestPage "NBZ RList";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A');
        P.OpenEdit();
        P.GoToKey('A');
        Row.Get('A');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=A/a|log=|rows=');
    end;

    [Test]
    procedure None_RC_First()
    var
        P: TestPage "NBZ RCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A');
        P.OpenEdit();
        P.GoToKey('A');
        Row.Get('A');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/|log=|rows=');
    end;

    [Test]
    procedure None_NL_First()
    var
        P: TestPage "NBZ NList";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A');
        P.OpenEdit();
        P.GoToKey('A');
        Row.Get('A');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=A/a|log=|rows=');
    end;

    [Test]
    procedure None_NC_First()
    var
        P: TestPage "NBZ NCard";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A');
        P.OpenEdit();
        P.GoToKey('A');
        Row.Get('A');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/|log=|rows=');
    end;

    [Test]
    procedure None_PL_First()
    var
        P: TestPage "NBZ List";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A');
        P.OpenEdit();
        P.GoToKey('A');
        Row.Get('A');
        Row.Delete();
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/|log=|rows=');
    end;

    [Test]
    procedure RenOne_LV_First()
    var
        P: TestPage "NBZ List";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A');
        P.OpenView();
        P.GoToKey('A');
        Row.Get('A');
        Row.Rename('X');
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=A/a|log=|rows=X,');
    end;

    [Test]
    procedure RenOne_LE_First()
    var
        P: TestPage "NBZ List";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A');
        P.OpenEdit();
        P.GoToKey('A');
        Row.Get('A');
        Row.Rename('X');
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=/|log=|rows=X,');
    end;

    [Test]
    procedure RenOne_CV_First()
    var
        P: TestPage "NBZ Card";
        Row: Record "NBZ Row";
        Log: Codeunit "NBZ Log";
    begin
        Setup('A');
        P.OpenView();
        P.GoToKey('A');
        Row.Get('A');
        Row.Rename('X');
        Commit();
        Log.Reset();
        asserterror
        begin
            P.FindFirstField(P.Descr, 'z');
            Error('noerr');
        end;
        Seen(P."Code".Value(), P.Descr.Value(), 'OBS|The row does not exist on the TestPage.|TestRowNotFound|cur=X/a|log=|rows=X,');
    end;
}
