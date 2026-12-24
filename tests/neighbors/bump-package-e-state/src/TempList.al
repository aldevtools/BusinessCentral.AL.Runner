// The probe's temporary list whose row is gone, logging to a copy of the shared trace and to a look-alike of it.
table 50110 "NB Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    // The probe's source table has an OnModify and no other trigger, and the rule compares that.
    trigger OnModify()
    begin
    end;
}

table 50111 "NB Trace Entry"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Seq; Integer) { AutoIncrement = true; }
        field(2; Line; Text[250]) { }
    }

    keys
    {
        key(PK; Seq) { Clustered = true; }
    }
}

codeunit 50112 "NB Trace"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        AlsoToTable: Boolean;

    procedure Add(Line: Text)
    var
        Entry: Record "NB Trace Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line));
            Entry.Insert();
        end;
    end;
}

codeunit 50113 "NB Look Alike"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        AlsoToTable: Boolean;
        Count: Integer;

    procedure Add(Line: Text)
    var
        Entry: Record "NB Trace Entry";
    begin
        Lines.Add(Line);
        Count += 1;
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line));
            Entry.Insert();
        end;
    end;
}

page 50114 "NB Temp List"
{
    PageType = List;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DelCur)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('del(' + Rec."Code" + ')');
                    Rec.Delete();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB Trace";

    trigger OnOpenPage()
    var
        Row: Record "NB Row";
    begin
        if Row.FindSet() then
            repeat
                Rec := Row;
                Rec.Insert();
            until Row.Next() = 0;
        Log.Add('open');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('agcr(' + Rec."Code" + ')');
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;
}

page 50115 "NB Temp List Look Alike"
{
    PageType = List;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DelCur)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('del(' + Rec."Code" + ')');
                    Rec.Delete();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB Look Alike";

    trigger OnOpenPage()
    var
        Row: Record "NB Row";
    begin
        if Row.FindSet() then
            repeat
                Rec := Row;
                Rec.Insert();
            until Row.Next() = 0;
        Log.Add('open');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('agcr(' + Rec."Code" + ')');
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;
}

codeunit 50116 "NB Temp List Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Initialize()
    var
        Row: Record "NB Row";
    begin
        Row.DeleteAll();
        AddRow('R1', 'one');
        AddRow('R2', 'two');
        AddRow('R3', 'three');
        Commit();
    end;

    local procedure AddRow(RowCode: Code[10]; RowName: Text[30])
    var
        Row: Record "NB Row";
    begin
        Row.Init();
        Row."Code" := RowCode;
        Row.Name := RowName;
        Row.Insert();
    end;

    [Test]
    procedure TempList_SharedTrace()
    var
        P: TestPage "NB Temp List";
    begin
        Initialize();
        P.OpenView();
        P.GoToKey('R2');
        P.DelCur.Invoke();
        if P."Code".Value() <> 'R1' then
            Error('cursor %1', P."Code".Value());
        P.Next();
        if P."Code".Value() <> 'R3' then
            Error('next %1', P."Code".Value());
        P.Close();
    end;

    [Test]
    procedure TempList_LookAlikeTrace()
    var
        P: TestPage "NB Temp List Look Alike";
    begin
        Initialize();
        P.OpenView();
        P.GoToKey('R2');
        P.DelCur.Invoke();
        if P."Code".Value() <> 'R1' then
            Error('cursor %1', P."Code".Value());
        P.Next();
        if P."Code".Value() <> 'R3' then
            Error('next %1', P."Code".Value());
        P.Close();
    end;
}
