// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/devenv-testing-pages
// Scope: in-scope (Cloud-compatible)
// Fixtures used: local behavior-defining objects
// BC versions: 27.5+
// local object: the page, its link and row triggers are part of the behavior measured.

table 59066 "OpenNew Assist Host Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; "Detail Code"; Code[20]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 59067 "OpenNew Assist Detail Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; "Before Assist"; Code[20]) { }
        field(3; Marker; Integer) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

page 59068 "OpenNew Assist Detail"
{
    PageType = CardPart;
    SourceTable = "OpenNew Assist Detail Row";
    ApplicationArea = All;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Code; Rec.Code)
                {
                    Editable = false;
                    trigger OnAssistEdit()
                    var
                        Detail: Record "OpenNew Assist Detail Row";
                        FilterGroup: Integer;
                        DetailCode: Text;
                    begin
                        if Rec.Code = '' then
                            exit;
                        FilterGroup := Rec.FilterGroup();
                        Rec.FilterGroup(4);
                        DetailCode := Rec.GetFilter(Code);
                        Rec.FilterGroup(FilterGroup);

                        Detail.Code := CopyStr(DetailCode, 1, MaxStrLen(Detail.Code));
                        Detail."Before Assist" := Rec.Code;
                        Detail.Marker := 1;
                        Detail.Insert(true);
                        Rec := Detail;
                        Rec."Before Assist" := 'LOCAL';
                    end;
                }
                field(Marker; Rec.Marker)
                {
                    trigger OnAssistEdit()
                    begin
                        Rec.Marker += 1;
                        Rec.Modify();
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        DisplayMarker := Rec.Marker;
    end;

    var
        DisplayMarker: Integer;
}

pageextension 59071 "OpenNew Assist Layout" extends "OpenNew Assist Detail"
{
    layout
    {
        addlast(General)
        {
            field(AssistInput; Rec."Before Assist") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        LastCode := Rec.Code;
    end;

    var
        LastCode: Code[20];
}

page 59069 "OpenNew Assist Host"
{
    PageType = Document;
    SourceTable = "OpenNew Assist Host Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Id; Rec.Id) { }
                field("Detail Code"; Rec."Detail Code") { }
            }
            part(Detail; "OpenNew Assist Detail")
            {
                SubPageLink = Code = field("Detail Code");
                UpdatePropagation = Both;
            }
        }
    }
}

codeunit 59070 "PAG OpenNew Assist Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OpenNewAssistEditReceivesTheLinkedKey()
    var
        Detail: Record "OpenNew Assist Detail Row";
        Host: TestPage "OpenNew Assist Host";
    begin
        Initialize();
        // [GIVEN] An empty CardPart linked to a stored OpenNew document.
        OpenHost(Host, 1, 'DETAIL-A');

        // [WHEN] AssistEdit runs on the part's primary key.

        Host.Detail.Code.AssistEdit();
        // [THEN] The inserted detail records the exact key that the trigger received.
        Detail.Get('DETAIL-A');
        Detail.TestField("Before Assist", 'DETAIL-A');
        Detail.TestField(Marker, 1);
        Host.Close();
    end;

    [Test]
    procedure OpenNewTrackingAssistUsesReturnedDetail()
    var
        Detail: Record "OpenNew Assist Detail Row";
        Host: TestPage "OpenNew Assist Host";
    begin
        Initialize();
        // [GIVEN] The first AssistEdit creates and returns a detail with a different buffer value.
        OpenHost(Host, 2, 'DETAIL-B');
        Host.Detail.Code.AssistEdit();

        // [WHEN] The test invokes AssistEdit on the part's marker.
        Host.Detail.Marker.AssistEdit();

        // [THEN] The trigger updates the same stored detail.
        Host.Detail.Marker.AssertEquals(2);
        Detail.Get('DETAIL-B');
        Detail.TestField(Marker, 2);
        Host.Close();
    end;

    local procedure OpenHost(var Host: TestPage "OpenNew Assist Host"; Id: Integer; DetailCode: Code[20])
    var
        Header: Record "OpenNew Assist Host Row";
    begin
        Host.OpenNew();
        Host.Id.SetValue(Id);
        Host."Detail Code".SetValue(DetailCode);
        Header.Get(Id);
    end;

    local procedure Initialize()
    var
        Header: Record "OpenNew Assist Host Row";
        Detail: Record "OpenNew Assist Detail Row";
    begin
        Detail.DeleteAll();
        Header.DeleteAll();
    end;
}
