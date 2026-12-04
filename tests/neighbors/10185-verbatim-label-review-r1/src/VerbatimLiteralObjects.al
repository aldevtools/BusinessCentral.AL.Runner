// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-al-literals
// Scope: in-scope
// Fixtures used: none (objects of the verbatim literal probe, used by VerbatimLiteralProperties.al)
// Verbatim text literals (@'...') in object, field, page, report, enum and attribute positions (al-runner issue 10185). Every
// position in this file compiles on BC 27, 28 and 29 (AL 16, 17, 18 and the CI compiler). Positions that do not compile are
// must-not-compile cases 4010 to 4017: [Scope(@'Cloud')], Locked = @'true', a blank between @ and the quote.
// Compile only (no value can be read in a test): ToolTip, Comment, ObsoleteReason, ObsoleteTag, the Obsolete and InherentPermissions
// attribute arguments in codeunit "LT VL Attributes", and the action Caption (TestAction has no Caption).
// BC versions: 27, 28, 29
// Objects whose properties hold verbatim literals (@'...'). Tables and pages come before the first codeunit of the file.
table 78120 "LT VL Caption Tab"
{
    Caption = @'Tab';
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Pk; Integer) { Caption = @'Cap'; }
        field(2; CapLocked; Integer) { Caption = @'Cap2', Locked = true; }
        field(3; CapMax; Integer) { Caption = @'abc', MaxLength = 2; }
        field(4; CapComment; Integer) { Caption = @'Cap4', Comment = @'c'; }
        field(5; CapMl; Integer) { CaptionML = ENU = @'Ml'; }
        field(6; Opt; Option) { OptionMembers = A,B; OptionCaption = @'X,Y'; }
        field(7; Init; Text[10]) { InitValue = @'iv'; }
        field(8; CapClass; Integer) { CaptionClass = @'3,cc'; }
        field(9; Rel; Code[10]) { TableRelation = "LT VL Rel Tab".Code where(Kind = const(@'X')); }
        field(10; RelFilter; Code[10]) { TableRelation = "LT VL Rel Tab".Code where(Kind = filter(@'X*')); }
        field(11; CountX; Integer) { FieldClass = FlowField; CalcFormula = count("LT VL Rel Tab" where(Kind = const(@'X'))); }
        field(12; Sub; Integer) { }
        field(13; Log; Text[30]) { }
        field(14; Plain; Integer) { Caption = 'Plain Cap'; }
        field(15; Tip; Integer) { ToolTip = @'tt'; Caption = @'TipCap'; }
        field(16; Old; Integer) { Description = @'d'; ObsoleteState = Pending; ObsoleteReason = @'r'; ObsoleteTag = @'1.0'; }
    }

    keys
    {
        key(PK; Pk) { Clustered = true; }
    }
}

table 78121 "LT VL Rel Tab"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Kind; Code[10]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

table 78122 "LT VL Locked Tab"
{
    Caption = @'TabL', Locked = true;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Pk; Integer) { }
    }

    keys
    {
        key(PK; Pk) { Clustered = true; }
    }
}

enum 78123 "LT VL Enum"
{
    value(0; A) { Caption = @'ev'; }
    value(1; B) { Caption = @'ev2', Locked = true; }
}

page 78124 "LT VL Card"
{
    Caption = @'pg';
    PageType = Card;
    SourceTable = "LT VL Caption Tab";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(PkCtl; Rec.Pk) { ApplicationArea = All; Caption = @'pf'; ToolTip = @'tt'; }
            field(CapCtl; Rec.Pk) { ApplicationArea = All; }
            field(Lit; @'lit') { ApplicationArea = All; Caption = 'LitCap'; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act) { ApplicationArea = All; Caption = @'ac'; trigger OnAction() begin end; }
        }
    }
}

report 78125 "LT VL Report"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Num; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Lit; @'col') { }
        }
        dataitem(RelRow; "LT VL Rel Tab")
        {
            DataItemTableView = where(Kind = const(@'X'));
            column(RelCode; Code) { }
        }
    }

    labels
    {
        RepLbl = @'rl';
    }
}

codeunit 78126 "LT VL Pub"
{
    [IntegrationEvent(false, false)]
    procedure OnFoo(var X: Text)
    begin
    end;
}

codeunit 78127 "LT VL Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"LT VL Pub", @'OnFoo', '', false, false)]
    local procedure OnFooVerbatim(var X: Text)
    begin
        X += 'hit;';
    end;

    [EventSubscriber(ObjectType::Table, Database::"LT VL Caption Tab", 'OnAfterValidateEvent', @'Sub', false, false)]
    local procedure OnAfterValidateSub(var Rec: Record "LT VL Caption Tab")
    begin
        Rec.Log := 'sub hit';
    end;
}

codeunit 78128 "LT VL Attributes"
{
    [Obsolete(@'why', @'1.0')]
    procedure ObsoleteVerbatim()
    begin
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"LT VL Rel Tab", @'R')]
    procedure InherentVerbatim(): Integer
    var
        Rel: Record "LT VL Rel Tab";
    begin
        exit(Rel.Count());
    end;
}

