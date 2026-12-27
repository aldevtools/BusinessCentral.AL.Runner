// Validation that leaves another value in its own control, on a request page whose extension has triggers (al-runner issue
// 11532), and the two neighbors that must not refuse: the same value, and the same page without an extension.

table 72130 "N10580 Flag"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

report 72131 "N10580 Writes Other"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; Opt)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        L.Add('base validate');
                        Opt := false;
                    end;
                }
            }
        }
        trigger OnOpenPage()
        begin
            L.Add('base open');
        end;
    }
    trigger OnPreReport()
    begin
        L.Add('base pre');
    end;

    var
        L: Codeunit "N10580 Log";
        Opt: Boolean;
}

reportextension 72132 "N10580 Writes Other Ext" extends "N10580 Writes Other"
{
    requestpage
    {
        layout
        {
            modify(F1)
            {
                trigger OnAfterValidate()
                var
                    L: Codeunit "N10580 Log";
                begin
                    L.Add('ext after');
                end;
            }
        }
        trigger OnOpenPage()
        var
            L: Codeunit "N10580 Log";
        begin
            L.Add('ext open');
        end;
    }
    trigger OnPreReport()
    var
        L: Codeunit "N10580 Log";
    begin
        L.Add('ext pre');
    end;
}

report 72133 "N10580 Writes Same"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; Opt)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        L.Add('base validate');
                        Opt := true;
                    end;
                }
            }
        }
        trigger OnOpenPage()
        begin
            L.Add('base open');
        end;
    }
    trigger OnPreReport()
    begin
        L.Add('base pre');
    end;

    var
        L: Codeunit "N10580 Log";
        Opt: Boolean;
}

reportextension 72134 "N10580 Writes Same Ext" extends "N10580 Writes Same"
{
    requestpage
    {
        layout
        {
            modify(F1)
            {
                trigger OnAfterValidate()
                var
                    L: Codeunit "N10580 Log";
                begin
                    L.Add('ext after');
                end;
            }
        }
        trigger OnOpenPage()
        var
            L: Codeunit "N10580 Log";
        begin
            L.Add('ext open');
        end;
    }
    trigger OnPreReport()
    var
        L: Codeunit "N10580 Log";
    begin
        L.Add('ext pre');
    end;
}

report 72135 "N10580 No Ext"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; Opt)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        L.Add('base validate');
                        Opt := false;
                    end;
                }
            }
        }
        trigger OnOpenPage()
        begin
            L.Add('base open');
        end;
    }
    trigger OnPreReport()
    begin
        L.Add('base pre');
    end;

    var
        L: Codeunit "N10580 Log";
        Opt: Boolean;
}

report 72136 "N10580 Ext Rewrites"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; First) { ApplicationArea = All; }
                field(F2; Second) { ApplicationArea = All; }
            }
        }
    }

    protected var
        First: Boolean;
        Second: Boolean;
}

reportextension 72137 "N10580 Ext Rewrites Ext" extends "N10580 Ext Rewrites"
{
    requestpage
    {
        layout
        {
            modify(F1)
            {
                trigger OnBeforeValidate()
                begin
                    First := false;
                end;
            }
            modify(F2)
            {
                trigger OnAfterValidate()
                begin
                    Second := false;
                end;
            }
        }
    }
    trigger OnPreReport()
    begin
    end;
}

report 72138 "N10580 Source Field"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage
    {
        SourceTable = "N10580 Flag";
        SourceTableTemporary = true;

        layout
        {
            area(Content)
            {
                field(F1; Rec.Flag)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        Rec.Flag := false;
                    end;
                }
            }
        }
        trigger OnOpenPage()
        begin
            Rec.Insert();
        end;
    }
}

reportextension 72139 "N10580 Source Field Ext" extends "N10580 Source Field"
{
    requestpage
    {
        trigger OnOpenPage()
        begin
        end;
    }
    trigger OnPreReport()
    begin
    end;
}

codeunit 72140 "N10580 Rewrite"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "N10580 Log";

    local procedure Seed()
    var
        Row: Record "N10580 Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        L.Take();
    end;

    local procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := L.Take();
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    [Test]
    [HandlerFunctions('OtherHandler')]
    procedure BaseOnValidateWritesAnotherValue()
    begin
        Seed();
        Report.RunModal(Report::"N10580 Writes Other", true);
    end;

    // The values BC gave for this shape (one extension, the same value).
    [Test]
    [HandlerFunctions('SameValueHandler')]
    procedure BaseOnValidateWritesTheSameValue()
    begin
        Seed();
        Report.RunModal(Report::"N10580 Writes Same", true);
        Check('base open;ext open;base validate;ext after;base pre;ext pre;');
    end;

    // BC runs the base OnValidate twice here (al-runner issue 11532); the change leaves this page alone.
    [Test]
    [HandlerFunctions('NoExtHandler')]
    procedure NoExtensionOnValidateWritesAnotherValue()
    begin
        Seed();
        Report.RunModal(Report::"N10580 No Ext", true);
        Check('base open;base validate;base validate;base pre;');
    end;

    [Test]
    [HandlerFunctions('BeforeHandler')]
    procedure ExtensionOnBeforeValidateRewritesTheControl()
    begin
        Seed();
        Report.RunModal(Report::"N10580 Ext Rewrites", true);
    end;

    [Test]
    [HandlerFunctions('AfterHandler')]
    procedure ExtensionOnAfterValidateRewritesTheControl()
    begin
        Seed();
        Report.RunModal(Report::"N10580 Ext Rewrites", true);
    end;

    [Test]
    [HandlerFunctions('SourceHandler')]
    procedure SourceTableFieldOnValidateWritesAnotherValue()
    begin
        Seed();
        Report.RunModal(Report::"N10580 Source Field", true);
    end;

    [RequestPageHandler]
    procedure OtherHandler(var RP: TestRequestPage "N10580 Writes Other")
    begin
        RP.F1.SetValue(true);
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure SameValueHandler(var RP: TestRequestPage "N10580 Writes Same")
    begin
        RP.F1.SetValue(true);
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure NoExtHandler(var RP: TestRequestPage "N10580 No Ext")
    begin
        RP.F1.SetValue(true);
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure BeforeHandler(var RP: TestRequestPage "N10580 Ext Rewrites")
    begin
        RP.F1.SetValue(true);
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure AfterHandler(var RP: TestRequestPage "N10580 Ext Rewrites")
    begin
        RP.F2.SetValue(true);
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure SourceHandler(var RP: TestRequestPage "N10580 Source Field")
    begin
        RP.F1.SetValue(true);
        RP.OK().Invoke();
    end;
}
