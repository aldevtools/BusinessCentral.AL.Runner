// An error in the save before another page's action: each hook of the save raises once.
codeunit 86665 "RH Log"
{
    SingleInstance = true;
    var
        Entries: Text;
        KindNo: Integer;
        Armed: Boolean;

    procedure Add(Line: Text)
    begin
        if Entries <> '' then
            Entries += ' ';
        Entries += Line;
    end;

    procedure Take(): Text
    var
        R: Text;
    begin
        R := '[' + Entries + ']';
        Entries := '';
        exit(R);
    end;

    procedure Arm(Kind: Integer)
    begin
        KindNo := Kind;
        Armed := true;
        Entries := '';
    end;

    // The hook of this kind raises, once.
    procedure Fire(Kind: Integer): Boolean
    begin
        if Armed and (Kind = KindNo) then begin
            Armed := false;
            exit(true);
        end;
        exit(false);
    end;

    procedure Stored(): Text
    var
        Row: Record "RH Row";
    begin
        if not Row.Get(10000) then
            exit('<none>');
        exit(Row.Description);
    end;
}
table 86665 "RH Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Description; Text[30]) { }
        field(3; Checked; Text[30])
        {
            trigger OnValidate()
            begin
                if Checked = 'BAD' then
                    Error('validate raised');
            end;
        }
    }
    keys { key(PK; "Line No.") { Clustered = true; } }

    trigger OnModify()
    var
        Log: Codeunit "RH Log";
        Missing: Record "RH Row";
    begin
        Log.Add('OnModify(st=' + Log.Stored() + ')');
        // Errors of the platform, not of Error() or TestField.
        if Log.Fire(9) then begin
            Missing."Line No." := 10000;
            Missing.Insert();
        end;
        if Log.Fire(11) then
            Missing.Get(999);
        if Log.Fire(12) then
            FieldError(Description, 'is wrong');
        if Log.Fire(1) then
            Error('table raised');
        if Log.Fire(3) then
            Validate(Checked, 'BAD');
        if Log.Fire(7) then
            TestField(Checked);
        if Log.Fire(8) then
            Error('');
    end;
}
tableextension 86665 "RH Row Ext" extends "RH Row"
{
    trigger OnAfterModify()
    var
        Log: Codeunit "RH Log";
    begin
        Log.Add('extAfter(st=' + Log.Stored() + ')');
        if Log.Fire(6) then
            Error('extension after raised');
    end;
}
codeunit 86666 "RH Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"RH Row", 'OnBeforeModifyEvent', '', false, false)]
    local procedure Before(var Rec: Record "RH Row")
    var
        Log: Codeunit "RH Log";
    begin
        if Rec.IsTemporary() then
            exit;
        Log.Add('subBefore');
        if Log.Fire(5) then
            Error('subscriber raised');
    end;

    [EventSubscriber(ObjectType::Table, Database::"RH Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure After(var Rec: Record "RH Row")
    var
        Log: Codeunit "RH Log";
        Twice: Record "RH Row";
    begin
        if Rec.IsTemporary() then
            exit;
        if Log.Fire(10) then begin
            Twice."Line No." := 10000;
            Twice.Insert();
        end;
    end;
}
page 86665 "RH Card"
{
    PageType = Card;
    SourceTable = "RH Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { field("Line No."; Rec."Line No.") { } field(Description; Rec.Description) { } } }
    actions
    {
        area(Processing)
        {
            action(Here)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Log: Codeunit "RH Log";
                begin
                    Log.Add('ACTION(st=' + Log.Stored() + ')');
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "RH Log";
    begin
        Log.Add('OnModifyRecord');
        if Log.Fire(2) then
            Error('page raised');
        if Log.Fire(4) then
            Rec.Validate(Checked, 'BAD');
        exit(true);
    end;
}
page 86666 "RH List"
{
    PageType = List;
    SourceTable = "RH Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field("Line No."; Rec."Line No.") { } field(Description; Rec.Description) { } } } }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "RH Log";
    begin
        Log.Add('OnModifyRecord');
        if Log.Fire(2) then
            Error('page raised');
        if Log.Fire(4) then
            Rec.Validate(Checked, 'BAD');
        exit(true);
    end;
}
table 86666 "RH W Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; "Line No."; Integer) { } }
    keys { key(PK; "Line No.") { Clustered = true; } }
}
page 86667 "RH W"
{
    PageType = Card;
    SourceTable = "RH W Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { field("Line No."; Rec."Line No.") { } } }
    actions
    {
        area(Processing)
        {
            action(Ping)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Log: Codeunit "RH Log";
                begin
                    Log.Add('ACTION(st=' + Log.Stored() + ')');
                end;
            }
        }
    }
}
