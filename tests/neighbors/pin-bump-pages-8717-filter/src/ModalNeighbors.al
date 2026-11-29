// Neighbors of the refusal of Last after a TestPage filter (ListValidateFilterRefresh.al:639-643 on page 97584, :134-190): the
// facts of that cell the refusal reads are the test's own OpenEdit and a page that declares OnAfterGetRecord as its only
// trigger and only plain properties. A page run modally (the shape of Microsoft's test codeunit 137038 "SCM Transfers",
// AssignPostedTransferReceiptLinesBlankItemNoToItemChargePurchase), a page with Editable = false or with another trigger keep
// main's answer under assumption testpage-filter-after-get-record-only-reads.
page 99586 "NB FL AGR ReadOnly List"
{
    PageType = List;
    SourceTable = "NB FL Line";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
    trigger OnAfterGetRecord()
    begin
        Log.Add('R(' + Rec.Name + ')');
    end;

    var
        Log: Codeunit "NB FL Log";
}

page 99587 "NB FL AGR OpenPage List"
{
    PageType = List;
    SourceTable = "NB FL Line";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Log.Add('O');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R(' + Rec.Name + ')');
    end;

    var
        Log: Codeunit "NB FL Log";
}

codeunit 99582 "NB FL Modal Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Line: Record "NB FL Line";
        Log: Codeunit "NB FL Log";
    begin
        Line.DeleteAll();
        AddRow(1, 'G0', 'A');
        AddRow(2, 'G1', 'B');
        AddRow(3, 'G1', 'C');
        Log.Take();
    end;

    local procedure AddRow(No: Integer; GroupCode: Code[10]; Name: Text[30])
    var
        Line: Record "NB FL Line";
    begin
        Line."Entry No." := No;
        Line."Group Code" := GroupCode;
        Line.Name := Name;
        Line.Insert();
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected %1, got %2', Expected, Actual);
    end;

    // Microsoft's shape: an Editable = false List run modally, the handler's filter, Last, then Previous.
    [Test]
    [HandlerFunctions('ReadOnlyFilterLastHandler')]
    procedure ReadOnlyList_RunModal_SetFilter_Last_Assumed()
    begin
        Seed();
        Page.RunModal(Page::"NB FL AGR ReadOnly List");
    end;

    // The cell's page run modally (not the test's OpenEdit).
    [Test]
    [HandlerFunctions('AgrFilterLastHandler')]
    procedure AgrList_RunModal_SetFilter_Last_Assumed()
    begin
        Seed();
        Page.RunModal(Page::"NB FL AGR List");
    end;

    // The test's OpenEdit on a page with Editable = false.
    [Test]
    procedure ReadOnlyList_OpenEdit_SetFilter_Last_Assumed()
    var
        P: TestPage "NB FL AGR ReadOnly List";
    begin
        Seed();
        P.OpenEdit();
        P.Filter.SetFilter("Group Code", 'G1');
        P.Last();
        Expect('C', P.Name.Value());
    end;

    // The test's OpenEdit on a page that also declares OnOpenPage.
    [Test]
    procedure OpenPageList_OpenEdit_SetFilter_Last_Assumed()
    var
        P: TestPage "NB FL AGR OpenPage List";
    begin
        Seed();
        P.OpenEdit();
        P.Filter.SetFilter("Group Code", 'G1');
        P.Last();
        Expect('C', P.Name.Value());
    end;

    [ModalPageHandler]
    procedure ReadOnlyFilterLastHandler(var P: TestPage "NB FL AGR ReadOnly List")
    begin
        P.Filter.SetFilter("Group Code", 'G1');
        P.Last();
        Expect('C', P.Name.Value());
        if not P.Previous() then
            Error('Previous found no row');
    end;

    [ModalPageHandler]
    procedure AgrFilterLastHandler(var P: TestPage "NB FL AGR List")
    begin
        P.Filter.SetFilter("Group Code", 'G1');
        P.Last();
        Expect('C', P.Name.Value());
        if not P.Previous() then
            Error('Previous found no row');
    end;
}
