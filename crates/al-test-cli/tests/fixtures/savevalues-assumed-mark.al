// A: a close only the assumption serves (a handler error). B: an OK that changes nothing, a pinned close. C: reads.
report 50891 "SVK Saved"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content) { }
        }
    }
}

reportextension 50891 "SVK Saved Ext" extends "SVK Saved"
{
    requestpage
    {
        layout
        {
            addlast(Content)
            {
                field(Flag; Flag) { ApplicationArea = All; }
                field(Note; Note) { ApplicationArea = All; }
            }
        }
    }

    // An extension that changes the run.
    trigger OnPreReport()
    begin
    end;

    var
        Flag: Boolean;
        Note: Text[30];
}

codeunit 50891 T
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mode: Option Fail,Keep,Read;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure A_AssumedClose()
    begin
        Mode := Mode::Fail;
        Commit();
        asserterror Report.RunModal(Report::"SVK Saved");
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure B_PinnedCloseUnchanged()
    begin
        Mode := Mode::Keep;
        Report.RunModal(Report::"SVK Saved");
        Commit();
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure C_Reads()
    begin
        Mode := Mode::Read;
        Report.RunModal(Report::"SVK Saved");
    end;

    [RequestPageHandler]
    procedure PageHandler(var RequestPage: TestRequestPage "SVK Saved")
    begin
        case Mode of
            Mode::Fail:
                begin
                    RequestPage.Note.SetValue('x');
                    Error('boom');
                end;
            Mode::Keep:
                RequestPage.OK().Invoke();
            Mode::Read:
                RequestPage.Cancel().Invoke();
        end;
    end;
}
