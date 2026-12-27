// The accepted shapes next to the new compile refusals of al-runner issues 10941 and 10944. Both binaries must run
// every test with the same outcome: nothing Business Central accepts is rejected.

table 78640 "NAT Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; Id) { } }

    trigger OnInsert()
    begin
        if Name = '' then
            Name := 'inserted';
    end;
}

interface "NAT 50100"
{
    procedure Answer(): Integer;
}

controladdin "NAT Addin"
{
    Scripts = 'a.js';

    event Ping();
}

profile "NAT Profile"
{
    RoleCenter = "NAT Role Center";
    Caption = 'NAT';
}

page 78641 "NAT Role Center"
{
    PageType = RoleCenter;
}

pagecustomization "NAT Custom" customizes "NAT Card"
{
}

enum 78642 "NAT Kind" implements "NAT 50100"
{
    Extensible = true;

    value(0; "A B") { Implementation = "NAT 50100" = "NAT Impl"; }
    value(1; B) { Implementation = "NAT 50100" = "NAT Impl"; }
}

codeunit 78643 "NAT Impl" implements "NAT 50100"
{
    procedure Answer(): Integer
    begin
        exit(7);
    end;
}

page 78644 "NAT Card"
{
    PageType = Card;
    SourceTable = "NAT Row";

    layout
    {
        area(Content)
        {
            field(Name; Rec.Name)
            {
                trigger OnValidate()
                begin
                    Rec.Name := UpperCase(Rec.Name);
                end;
            }
            usercontrol(Addin; "NAT Addin")
            {
                trigger Ping()
                begin
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
    end;
}

report 78645 "NAT Report"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "NAT Row")
        {
            trigger OnAfterGetRecord()
            begin
                Seen += 1;
            end;
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(Note; Note)
                {
                    trigger OnValidate()
                    begin
                        Tidy();
                    end;
                }
            }
        }

        trigger OnOpenPage()
        begin
            Tidy();
        end;

        local procedure Tidy()
        begin
            Note := 'tidy';
        end;
    }

    var
        Seen: Integer;
        Note: Text;
}

reportextension 78646 "NAT Report Ext" extends "NAT Report"
{
    dataset
    {
        modify(Row)
        {
            trigger OnAfterAfterGetRecord()
            begin
                Count2();
            end;
        }
    }

    local procedure Count2()
    begin
    end;
}

// A request page trigger of an extension on a report that no test runs: it only has to compile.
report 78649 "NAT Other Report"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "NAT Row") { }
    }
}

reportextension 78650 "NAT Other Report Ext" extends "NAT Other Report"
{
    requestpage
    {
        trigger OnOpenPage()
        begin
        end;
    }
}

enumextension 78651 "NAT Kind Ext" extends "NAT Kind"
{
    value(2; C) { Implementation = "NAT 50100" = "NAT Impl"; }
    value(5; "7") { Implementation = "NAT 50100" = "NAT Impl"; }
}

tableextension 78653 "NAT Row Ext" extends 78640
{
    fields
    {
        field(78640; Extra; Integer) { }
    }

    trigger OnBeforeInsert()
    begin
        Rec.Extra := 3;
    end;
}

permissionset 78652 "NAT Set"
{
    Permissions = tabledata "NAT Row" = R;
}

pageextension 78647 "NAT Card Ext" extends "NAT Card"
{
    layout
    {
        modify(Name)
        {
            trigger OnAfterValidate()
            begin
                Rec.Name := Rec.Name + '!';
            end;
        }
    }
}

codeunit 78648 "NAT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TableTrigger()
    var
        Row: Record "NAT Row";
    begin
        Row.Id := 1;
        Row.Insert(true);
        if Row.Name <> 'inserted' then
            Error('name %1', Row.Name);
    end;

    [Test]
    procedure PageFieldAndModifyTriggers()
    var
        Card: TestPage "NAT Card";
    begin
        Card.OpenNew();
        Card.Name.SetValue('x');
        if Card.Name.Value() <> 'X!' then
            Error('value %1', Card.Name.Value());
        Card.Close();
    end;

    [Test]
    procedure InterfaceAndQuotedEnumValue()
    var
        I: Interface "NAT 50100";
        K: Enum "NAT Kind";
    begin
        K := K::"A B";
        I := K;
        if I.Answer() <> 7 then
            Error('answer %1', I.Answer());
    end;

    [Test]
    procedure EnumValueNamedByANumber()
    var
        K: Enum "NAT Kind";
    begin
        K := K::"7";
        if K.AsInteger() <> 5 then
            Error('ordinal %1', K.AsInteger());
    end;

    [Test]
    procedure ExtensionOfATableByItsNumber()
    var
        Row: Record "NAT Row";
    begin
        Row.Id := 2;
        Row.Insert(true);
        if Row.Extra <> 3 then
            Error('extra %1', Row.Extra);
    end;

    [Test]
    procedure ProcedureNamedLikeAnEventHandler()
    begin
        if "Timer::Elapsed"() <> 4 then
            Error('procedure');
    end;

    local procedure "Timer::Elapsed"(): Integer
    begin
        exit(4);
    end;

    [Test]
    procedure ReportWithExtensionTriggers()
    var
        Rep: Report "NAT Report";
    begin
        Rep.UseRequestPage(false);
        Rep.Run();
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure RequestPageWithProcedure()
    begin
        Report.Run(Report::"NAT Report", true);
    end;

    [RequestPageHandler]
    procedure RequestHandler(var Page: TestRequestPage "NAT Report")
    begin
        Page.Note.SetValue('n');
        Page.OK().Invoke();
    end;
}
