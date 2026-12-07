// Neighbors the dialog rule does not read: a dialog over a source table, a Code variable, a PromptDialog, a List without a
// source table and a control that a page extension adds. Each test asserts the stored key an exact entry would give.
page 50120 "NB SVD Confirm Src"
{
    PageType = ConfirmationDialog;
    SourceTable = "NB SVD Project";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(ProjectCtl; ProjectFilter) { ApplicationArea = All; TableRelation = "NB SVD Project"; }
        }
    }

    var
        ProjectFilter: Text[1024];
}

page 50121 "NB SVD Confirm Code"
{
    PageType = ConfirmationDialog;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(CodeCtl; CodeText) { ApplicationArea = All; TableRelation = "NB SVD Project"; }
        }
    }

    var
        CodeText: Code[20];
}

page 50122 "NB SVD Prompt"
{
    PageType = PromptDialog;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Prompt)
        {
            field(ProjectCtl; ProjectFilter) { ApplicationArea = All; TableRelation = "NB SVD Project"; }
        }
    }

    var
        ProjectFilter: Text[1024];
}

page 50123 "NB SVD Worksheet"
{
    PageType = Worksheet;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(ProjectCtl; ProjectFilter) { ApplicationArea = All; TableRelation = "NB SVD Project"; }
        }
    }

    var
        ProjectFilter: Text[1024];
}

pageextension 50124 "NB SVD Confirm Ext" extends "NB SVD Confirm"
{
    layout
    {
        addlast(Content)
        {
            field(ExtCtl; ExtText) { ApplicationArea = All; TableRelation = "NB SVD Project"; }
        }
    }

    var
        ExtText: Text[1024];
}

codeunit 50151 "NB SVD Extras"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Seen: Text;

    local procedure Seed()
    var
        Project: Record "NB SVD Project";
    begin
        Project.DeleteAll();
        Project."Code" := 'PRJ-001';
        Project.Insert();
    end;

    local procedure Same(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    [ModalPageHandler]
    procedure HSource(var TP: TestPage "NB SVD Confirm Src")
    begin
        TP.ProjectCtl.SetValue('prj-001');
        Seen := TP.ProjectCtl.Value();
        TP.Yes().Invoke();
    end;

    [ModalPageHandler]
    procedure HCode(var TP: TestPage "NB SVD Confirm Code")
    begin
        TP.CodeCtl.SetValue('prj-001');
        Seen := TP.CodeCtl.Value();
        TP.Yes().Invoke();
    end;

    [ModalPageHandler]
    procedure HPrompt(var TP: TestPage "NB SVD Prompt")
    begin
        TP.ProjectCtl.SetValue('prj-001');
        Seen := TP.ProjectCtl.Value();
    end;

    [ModalPageHandler]
    procedure HWorksheet(var TP: TestPage "NB SVD Worksheet")
    begin
        TP.ProjectCtl.SetValue('prj-001');
        Seen := TP.ProjectCtl.Value();
        TP.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HExt(var TP: TestPage "NB SVD Confirm")
    begin
        TP.ExtCtl.SetValue('prj-001');
        Seen := TP.ExtCtl.Value();
        TP.Yes().Invoke();
    end;

    [Test]
    [HandlerFunctions('HSource')]
    procedure Confirm_SourceTable_Lower()
    var
        Dlg: Page "NB SVD Confirm Src";
    begin
        Seed();
        Dlg.RunModal();
        Same(Seen, 'PRJ-001');
    end;

    [Test]
    [HandlerFunctions('HCode')]
    procedure Confirm_CodeVariable_Lower()
    var
        Dlg: Page "NB SVD Confirm Code";
    begin
        Seed();
        Dlg.RunModal();
        Same(Seen, 'PRJ-001');
    end;

    [Test]
    [HandlerFunctions('HPrompt')]
    procedure Prompt_Lower()
    var
        Dlg: Page "NB SVD Prompt";
    begin
        Seed();
        Dlg.RunModal();
        Same(Seen, 'PRJ-001');
    end;

    [Test]
    [HandlerFunctions('HWorksheet')]
    procedure Worksheet_Lower()
    var
        Dlg: Page "NB SVD Worksheet";
    begin
        Seed();
        Dlg.RunModal();
        Same(Seen, 'PRJ-001');
    end;

    [Test]
    [HandlerFunctions('HExt')]
    procedure Confirm_ExtensionControl_Lower()
    var
        Dlg: Page "NB SVD Confirm";
    begin
        Seed();
        Dlg.RunModal();
        Same(Seen, 'PRJ-001');
    end;
}
