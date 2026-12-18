table 55210 "Neutral Action Header"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Description; Text[50]) { }
        field(3; Saves; Integer) { }
    }

    keys { key(PK; Id) { Clustered = true; } }

    trigger OnModify()
    begin
        Saves += 1;
    end;
}

tableextension 55211 "Neutral Action Link Ext" extends "Neutral Action Header"
{
    fields
    {
        field(4; "Related Code"; Code[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("Neutral Action Detail"."Related Code" where(Id = field(Id)));
        }
        field(5; "Detail Label"; Text[30])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("Neutral Action Detail".LabelText where(Id = field(Id)));
        }
        field(6; "By Sequence"; Text[30])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("Neutral Action Detail".LabelText where(SequenceNo = field(Id)));
        }
        field(7; "Total Sequence"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("Neutral Action Detail".SequenceNo where(Id = field(Id)));
        }
        field(8; "Detail Count"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("Neutral Action Detail" where(Id = field(Id)));
        }
        field(9; "Has Detail"; Boolean)
        {
            FieldClass = FlowField;
            CalcFormula = exist("Neutral Action Detail" where(Id = field(Id)));
        }
        field(10; "Negative Sequence"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = -sum("Neutral Action Detail".SequenceNo where(Id = field(Id)));
        }
    }
}

table 55212 "Neutral Action Detail"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Related Code"; Code[20]) { }
        field(3; LabelText; Text[30]) { }
        field(4; SequenceNo; Integer) { }
        field(5; LinkText; Text[50]) { }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

page 55213 "Neutral Action Lines"
{
    PageType = ListPart;
    SourceTable = "Neutral Action Detail";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LabelText; Rec.LabelText) { }
            }
        }
    }
}

page 55214 "Neutral Action Facts"
{
    PageType = CardPart;
    SourceTable = "Neutral Action Detail";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(LabelText; Rec.LabelText) { }
        }
    }
}

page 55215 "Neutral Action Host"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Extra1; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Extra2; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Extra3; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Extra4; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Extra5; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Extra6; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Extra7; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Extra8; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
                Visible = false;
            }
            part(Extra9; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
                Visible = false;
            }
            part(Extra10; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
                Visible = false;
            }
        }
    }
}

page 55216 "Neutral Action Modal"
{
    PageType = Document;
    SourceTable = "Neutral Action Detail";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(LabelText; Rec.LabelText) { }
            }
        }
    }
}

codeunit 55217 "Neutral Action Worker"
{
    procedure ChangeDocument(var Host: Record "Neutral Action Header"; ShowModal: Boolean)
    var
        Writer: Record "Neutral Action Header";
        Detail: Record "Neutral Action Detail";
        Workspace: Page "Neutral Action Modal";
    begin
        Detail.Get(Host.Id);
        Detail."Related Code" := 'LINKED';
        Detail.Modify();
        Host.CalcFields("Related Code");
        Host.TestField("Related Code", 'LINKED');
        Commit();

        if ShowModal then begin
            Detail.SetRange(Id, Host.Id);
            Workspace.SetTableView(Detail);
            Workspace.RunModal();
        end;

        Writer.Get(Host.Id);
        Writer.Description := 'Stored by action';
        Writer.Modify(true);
        Commit();
    end;
}

pageextension 55218 "Neutral Action Host Ext" extends "Neutral Action Host"
{
    actions
    {
        addlast(Processing)
        {
            action(WriteWithModal)
            {
                Caption = 'Write with modal';
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Rec.Description := Rec.Description;
                    Worker.ChangeDocument(Rec, true);
                end;
            }
            action(WriteAfterRestoringField)
            {
                Caption = 'Write after restoring a field';
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                    PreviousDescription: Text[50];
                begin
                    PreviousDescription := Rec.Description;
                    Rec.Description := 'Temporary action value';
                    Rec.Description := PreviousDescription;
                    Worker.ChangeDocument(Rec, false);
                end;
            }
            action(WriteWithoutModal)
            {
                Caption = 'Write without modal';
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

page 55220 "Neutral Doc Header Lines"
{
    PageType = ListPart;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Description; Rec.Description) { }
            }
        }
    }
}

page 55221 "Neutral Doc One Fact"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
            action(RestoreCounter)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                    Previous: Integer;
                begin
                    Previous := Rec.Saves;
                    Rec.Saves := 42;
                    Rec.Saves := Previous;
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

page 55222 "Neutral Doc Two Lists"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
            part(SecondLines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

page 55223 "Neutral Doc Other Link"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Saves);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

page 55224 "Neutral Doc Header Link"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Doc Header Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

page 55225 "Neutral Doc List Only"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
            action(WriteAssigned)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Rec.Description := Rec.Description;
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

page 55226 "Neutral Doc Empty Lines"
{
    PageType = ListPart;
    SourceTable = "Neutral Action Detail";
    SourceTableView = where(Id = const(-1));
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LabelText; Rec.LabelText) { }
            }
        }
    }
}

page 55227 "Neutral Doc Mixed Parts"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
            part(Pair; "Neutral Action Lines")
            {
                SubPageLink = SequenceNo = field(Saves), Id = field(Id);
            }
            part(Restricted; "Neutral Action Lines")
            {
                SubPageLink = SequenceNo = field(Saves), Id = field(Id), LabelText = const('Absent');
            }
            part(Unlinked; "Neutral Doc Empty Lines") { }
        }
        area(FactBoxes)
        {
            part(Sorted; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
                SubPageView = sorting(Id);
            }
            part(Filtered; "Neutral Action Facts")
            {
                SubPageLink = LabelText = const('Absent'), Id = field(Id), SequenceNo = field(Saves);
            }
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Triple; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id), SequenceNo = field(Saves), LinkText = field(Description);
            }
            part(RestrictedLines; "Neutral Action Lines")
            {
                SubPageLink = SequenceNo = const(2), Id = field(Id), LabelText = const('Absent');
            }
            part(HiddenDetails; "Neutral Action Facts")
            {
                Visible = ShowAdditional;
                SubPageLink = Id = field(Id);
            }
            part(HiddenLines; "Neutral Doc Empty Lines") { Visible = ShowAdditional; }
            part(OtherHiddenLines; "Neutral Doc Empty Lines") { Visible = ShowAdditional; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Rec.Description := Rec.Description;
                    Worker.ChangeDocument(Rec, true);
                end;
            }
            action(ReadLabelLookup)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "PAG Doc Independent Writer";
                begin
                    Rec.Description := Rec.Description;
                    Rec.CalcFields("Detail Label");
                    Rec.TestField("Detail Label", 'Existing line');
                    Worker.StoreHeader(Rec, true);
                end;
            }
            action(ReadNonKeyLookup)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "PAG Doc Independent Writer";
                begin
                    Rec.Description := Rec.Description;
                    Rec.CalcFields("By Sequence");
                    Rec.TestField("By Sequence", 'Existing line');
                    Worker.StoreHeader(Rec, true);
                end;
            }
            action(ReadSum)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "PAG Doc Independent Writer";
                begin
                    Rec.Description := Rec.Description;
                    Rec.CalcFields("Total Sequence");
                    Rec.TestField("Total Sequence", 31);
                    Worker.StoreHeader(Rec, true);
                end;
            }
            action(ReadCount)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "PAG Doc Independent Writer";
                begin
                    Rec.Description := Rec.Description;
                    Rec.CalcFields("Detail Count");
                    Rec.TestField("Detail Count", 1);
                    Worker.StoreHeader(Rec, true);
                end;
            }
            action(ReadExist)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "PAG Doc Independent Writer";
                begin
                    Rec.Description := Rec.Description;
                    Rec.CalcFields("Has Detail");
                    Rec.TestField("Has Detail", true);
                    Worker.StoreHeader(Rec, true);
                end;
            }
            action(ReadNegatedSum)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "PAG Doc Independent Writer";
                begin
                    Rec.Description := Rec.Description;
                    Rec.CalcFields("Negative Sequence");
                    Rec.TestField("Negative Sequence", -31);
                    Worker.StoreHeader(Rec, true);
                end;
            }
            action(ReadTwo)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "PAG Doc Independent Writer";
                begin
                    Rec.CalcFields("Detail Label", "Detail Count");
                    Rec.TestField("Detail Label", 'Existing line');
                    Rec.TestField("Detail Count", 1);
                    Worker.StoreHeader(Rec, true);
                end;
            }
        }
    }

    var
        ShowAdditional: Boolean;
}

page 55229 "Neutral Doc Constant Link"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = const(12);
            }
            part(SecondLines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

page 55230 "Neutral Doc Changed Value"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
            part(SecondLines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Rec.Description := 'Pending value';
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

codeunit 55219 "Neutral Action Save Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Run validation before any stale reads and leave the intentional refusals last.
    [Test]
    procedure Document_Action_ValidateNoParts_RejectsCodeLookup()
    // CLAIM: Without parts, Validate rejects the Code lookup before either header write.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc NoParts Write";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        asserterror Host.ValidateLink.Invoke();
        if GetLastErrorText() <> 'The type of the Related Code FlowField in the Neutral Action Header table must be Decimal.' then
            Error('Unexpected validation error [%1].', GetLastErrorText());

        Header.Get(31);
        Header.TestField(Description, 'Original');
        Header.TestField(Saves, 0);
    end;

    [Test]
    procedure Document_Action_ValidateLinked_RejectsCodeLookup()
    // CLAIM: With a linked list and CardPart, Validate rejects the Code lookup before either header write.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Linked Write";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        asserterror Host.ValidateLink.Invoke();
        if GetLastErrorText() <> 'The type of the Related Code FlowField in the Neutral Action Header table must be Decimal.' then
            Error('Unexpected validation error [%1].', GetLastErrorText());

        Header.Get(31);
        Header.TestField(Description, 'Original');
        Header.TestField(Saves, 0);
    end;

    [Test]
    procedure Document_Action_LinkedCodeList_KeepsCommittedWrite()
    // CLAIM: A list on the original lookup table leaves the committed description visible and stored.
    var
        Header: Record "Action Header Row";
        Document: TestPage "PAG Direct Linked Document";
    begin
        InitializeLinked(Header);
        Document.OpenView();
        Document.GoToRecord(Header);
        Document.CalculateAndWrite.Invoke();
        Header.Get(1);
        Header.TestField(Description, 'Written by action');
        Document.Description.AssertEquals('Written by action');
        Document.Close();
    end;

    [Test]
    [HandlerFunctions('CloseWorkspace')]
    procedure CleanViewDocumentWithPartsAndModalKeepsCommittedWrite()
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Action Host";
    begin
        Initialize(Header, 1);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteWithModal.Invoke();
        VerifySaved(Header, Host);
    end;

    [Test]
    procedure CleanViewDocumentWithPartsKeepsCommittedWriteWithoutModal()
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Action Host";
    begin
        Initialize(Header, 2);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteWithoutModal.Invoke();
        VerifySaved(Header, Host);
    end;

    [Test]
    procedure CleanViewDocumentKeepsCommittedWriteAfterRestoringAField()
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Action Host";
    begin
        Initialize(Header, 4);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteAfterRestoringField.Invoke();
        VerifySaved(Header, Host);
    end;

    [Test]
    procedure Document_Action_OneCardPart_KeepsCommittedWrite()
    // CLAIM: With one list and one linked CardPart, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc One Fact";
    begin
        Initialize(Header, 11);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();
        Header.Get(11);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Lines.LabelText.AssertEquals('Existing line');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_TwoListParts_KeepsCommittedWrite()
    // CLAIM: With two linked lists, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc Two Lists";
    begin
        Initialize(Header, 12);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();
        Header.Get(12);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.SecondLines.LabelText.AssertEquals('Existing line');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_NonKeyLink_KeepsCommittedWrite()
    // CLAIM: With a list linked to the non-key save counter and rows at both counter values, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc Other Link";
        Other: Record "Neutral Action Detail";
    begin
        Initialize(Header, 13);
        Other.Id := 0;
        Other.LabelText := 'Other line';
        Other.Insert();
        Commit();
        Clear(Other);
        Other.Id := 1;
        Other.LabelText := 'Updated link';
        Other.Insert();
        Commit();
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();
        Header.Get(13);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Lines.LabelText.AssertEquals('Updated link');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_SameTableList_KeepsCommittedWrite()
    // CLAIM: With a list over the header table, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc Header Link";
    begin
        Initialize(Header, 14);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();
        Header.Get(14);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Lines.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_NoCardParts_KeepsCommittedWrite()
    // CLAIM: With a single linked list and no CardPart, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc List Only";
    begin
        Initialize(Header, 15);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();
        Header.Get(15);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Lines.LabelText.AssertEquals('Existing line');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_EmptyList_KeepsCommittedWrite()
    // CLAIM: With no matching rows for the list linked to the save counter, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc Other Link";
    begin
        Initialize(Header, 16);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();
        Header.Get(16);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        if Host.Lines.First() then
            Error('Expected no linked detail.');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_RestoredCounter_KeepsCommittedWrite()
    // CLAIM: With the save counter restored before the modal, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc One Fact";
    begin
        Initialize(Header, 17);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.RestoreCounter.Invoke();
        Header.Get(17);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Lines.LabelText.AssertEquals('Existing line');
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('CloseWorkspace')]
    procedure Document_Action_MixedParts_KeepsCommittedWrite()
    // CLAIM: With a layout declaring field links, constant filters and hidden parts, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc Mixed Parts";
    begin
        Initialize(Header, 18);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();
        Header.Get(18);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Lines.LabelText.AssertEquals('Existing line');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_AssignNoParts_KeepsCommittedWrite()
    // CLAIM: Without parts, direct assignment of the lookup leaves the committed description intact.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc NoParts Write";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.AssignLink.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_AssignLinked_KeepsCommittedWrite()
    // CLAIM: With a linked list and CardPart, direct assignment of the lookup leaves the committed description intact.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Linked Write";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.AssignLink.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_TwoCards_KeepsCommittedWrite()
    // CLAIM: With 1 list part(s) and 2 CardPart(s) the action writes the stored description once.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Two Cards";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_SevenCards_KeepsCommittedWrite()
    // CLAIM: With 1 list part(s) and 7 CardPart(s) the action writes the stored description once.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Seven Cards";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_NineCards_KeepsCommittedWrite()
    // CLAIM: With 1 list part(s) and 9 CardPart(s) the action writes the stored description once.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Nine Cards";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_OnlyCard_KeepsCommittedWrite()
    // CLAIM: With 0 list part(s) and 1 CardPart(s) the action writes the stored description once.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Only Card";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_ThreeLists_KeepsCommittedWrite()
    // CLAIM: With 3 list part(s) and 1 CardPart(s) the action writes the stored description once.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Three Lists";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_HiddenCard_KeepsCommittedWrite()
    // CLAIM: One expression-hidden CardPart next to a list leaves a single stored write.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Hidden Card";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_Propagation_KeepsCommittedWrite()
    // CLAIM: The linked list with UpdatePropagation = Both leaves the committed header intact.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Propagation";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_ReadOnly_KeepsCommittedWrite()
    // CLAIM: The linked list with Editable = false leaves the committed header intact.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc ReadOnly";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_Disabled_KeepsCommittedWrite()
    // CLAIM: The linked list with Enabled = false leaves the committed header intact.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Disabled";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_Sorted_KeepsCommittedWrite()
    // CLAIM: The linked list with SubPageView = sorting(Id) leaves the committed header intact.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Sorted";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_Rows2_KeepsCommittedWrite()
    // CLAIM: The linked view matches 2 details while the header is written once.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Multiple Rows";
        Detail: Record "Neutral Action Detail";
        Index: Integer;
    begin
        Initialize(Header, 31);
        Detail.Get(31);
        Detail.SequenceNo := 31;
        Detail.Modify();
        for Index := 2 to 2 do begin
            Detail.Id := 31 + Index;
            Detail.Insert();
        end;
        Commit();
        Detail.SetRange(SequenceNo, 31);
        if Detail.Count() <> 2 then
            Error('Wrong detail count.');
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Lines.LabelText.AssertEquals('Existing line');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_Rows257_KeepsCommittedWrite()
    // CLAIM: The linked view matches 257 details while the header is written once.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Multiple Rows";
        Detail: Record "Neutral Action Detail";
        Index: Integer;
    begin
        Initialize(Header, 31);
        Detail.Get(31);
        Detail.SequenceNo := 31;
        Detail.Modify();
        for Index := 2 to 257 do begin
            Detail.Id := 31 + Index;
            Detail.Insert();
        end;
        Commit();
        Detail.SetRange(SequenceNo, 31);
        if Detail.Count() <> 257 then
            Error('Wrong detail count.');
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Lines.LabelText.AssertEquals('Existing line');
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('CloseWorkspace')]
    procedure Document_Action_MixedLabelLookup_KeepsCommittedWrite()
    // CLAIM: The mixed Document calculates Detail Label and retains the single committed header write.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc Mixed Parts";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.ReadLabelLookup.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('CloseWorkspace')]
    procedure Document_Action_MixedNonKeyLookup_KeepsCommittedWrite()
    // CLAIM: The mixed Document calculates By Sequence and retains the single committed header write.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc Mixed Parts";
        Detail: Record "Neutral Action Detail";
    begin
        Initialize(Header, 31);
        Detail.Get(31);
        Detail.SequenceNo := 31;
        Detail.Modify();
        Commit();
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.ReadNonKeyLookup.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('CloseWorkspace')]
    procedure Document_Action_MixedSum_KeepsCommittedWrite()
    // CLAIM: The mixed Document calculates Total Sequence and retains the single committed header write.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc Mixed Parts";
        Detail: Record "Neutral Action Detail";
    begin
        Initialize(Header, 31);
        Detail.Get(31);
        Detail.SequenceNo := 31;
        Detail.Modify();
        Commit();
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.ReadSum.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('CloseWorkspace')]
    procedure Document_Action_MixedCount_KeepsCommittedWrite()
    // CLAIM: The mixed Document calculates Detail Count and retains the single committed header write.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc Mixed Parts";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.ReadCount.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('CloseWorkspace')]
    procedure Document_Action_MixedExist_KeepsCommittedWrite()
    // CLAIM: The mixed Document calculates Has Detail and retains the single committed header write.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc Mixed Parts";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.ReadExist.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('CloseWorkspace')]
    procedure Document_Action_MixedNegatedSum_KeepsCommittedWrite()
    // CLAIM: The mixed Document calculates Negative Sequence and retains the single committed header write.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc Mixed Parts";
        Detail: Record "Neutral Action Detail";
    begin
        Initialize(Header, 31);
        Detail.Get(31);
        Detail.SequenceNo := 31;
        Detail.Modify();
        Commit();
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.ReadNegatedSum.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('CloseWorkspace')]
    procedure Document_Action_TwoFlowFields_KeepsCommittedWrite()
    // CLAIM: Two changed calculated fields still leave the action as the only writer.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc Mixed Parts";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.ReadTwo.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('CloseWorkspace')]
    procedure Document_Action_OtherPair_KeepsCommittedWrite()
    // CLAIM: With an extra text link declared on the mixed layout, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc OtherPair";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('CloseWorkspace')]
    procedure Document_Action_OtherFilter_KeepsCommittedWrite()
    // CLAIM: With a label constant declared on the mixed layout, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc OtherFilter";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('CloseWorkspace')]
    procedure Document_Action_OtherView_KeepsCommittedWrite()
    // CLAIM: With a descending view declared on the mixed layout, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc OtherView";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_NoCardsAssigned_KeepsCommittedWrite()
    // CLAIM: A self-assignment on a list-only Document does not introduce another write.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc List Only";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteAssigned.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_SourceView_KeepsCommittedWrite()
    // CLAIM: With a SourceTableView declared on the list, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc SourceView";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Lines.LabelText.AssertEquals('Existing line');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_AfterGet_KeepsCommittedWrite()
    // CLAIM: With OnAfterGetRecord defined on the list, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc AfterGet";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Lines.LabelText.AssertEquals('Existing line');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_AfterCurrent_KeepsCommittedWrite()
    // CLAIM: With OnAfterGetCurrRecord defined on the list, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc AfterCurrent";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Lines.LabelText.AssertEquals('Existing line');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_Extended_KeepsCommittedWrite()
    // CLAIM: With a page extension declared for the list, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Extended";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Lines.LabelText.AssertEquals('Existing line');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_Subscribed_KeepsCommittedWrite()
    // CLAIM: With a subscriber registered for the list row event, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Subscribed";
    begin
        Initialize(Header, 31);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Lines.LabelText.AssertEquals('Existing line');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_Derived_KeepsCommittedWrite()
    // CLAIM: The list with an insert trigger on the part table retains its detail and the single committed header write.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Derived";
        Derived: Record "PAG Doc Derived Detail";
    begin
        Initialize(Header, 31);
        Derived.Id := 31;
        Derived.Insert(true);
        Commit();
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();

        Header.Get(31);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Lines.LabelText.AssertEquals('Derived line');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_BoundCalculated_KeepsCommittedWrite()
    // CLAIM: With a control bound to the calculated lookup, only the action writes the header.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Host Bound";
    begin
        Initialize(Header, 41);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();
        Header.Get(41);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_BoundAssigned_KeepsCommittedWrite()
    // CLAIM: With a control bound to the assigned lookup, only the action writes the header.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Host Bound";
    begin
        Initialize(Header, 41);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.AssignLink.Invoke();
        Header.Get(41);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_ReadRow_KeepsCommittedWrite()
    // CLAIM: With OnAfterGetRecord defined on the host, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Host ReadRow";
    begin
        Initialize(Header, 41);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();
        Header.Get(41);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_ReadCurrent_KeepsCommittedWrite()
    // CLAIM: With OnAfterGetCurrRecord defined on the host, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Host ReadCurrent";
    begin
        Initialize(Header, 41);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();
        Header.Get(41);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_HostView_KeepsCommittedWrite()
    // CLAIM: With sorting on the primary key declared on the host, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Host HostView";
    begin
        Initialize(Header, 41);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();
        Header.Get(41);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_Extension_KeepsCommittedWrite()
    // CLAIM: With an extension declaring a host row trigger, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Host Extension";
    begin
        Initialize(Header, 41);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();
        Header.Get(41);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_Subscriber_KeepsCommittedWrite()
    // CLAIM: With a subscriber registered for the host row event, the action writes the header once and the page shows the committed description.
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "PAG Doc Host Subscriber";
    begin
        Initialize(Header, 41);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();
        Header.Get(41);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure Document_Action_RenamedFields_KeepsCommittedWrite()
    // CLAIM: A smaller second schema with renamed fields, a single list and its own action keeps one committed write.
    var
        Head: Record "PAG Alternate Head";
        Line: Record "PAG Alternate Line";
        Host: TestPage "PAG Alternate Document";
    begin
        InitializeAlternate();
        Head.Number := 42;
        Head.Narrative := 'Initial';
        Head.Insert();
        Line.Number := 42;
        Line.Reference := 'SECOND';
        Line.DisplayText := 'Shown';
        Line.Insert();
        Commit();
        Host.OpenView();
        Host.GoToRecord(Head);
        Host.WriteHeader.Invoke();
        Head.Get(42);
        Head.TestField(Narrative, 'Changed');
        Head.TestField(Revisions, 1);
        Host.Narrative.AssertEquals('Changed');
        Host.Lines.DisplayText.AssertEquals('Shown');
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('CloseWorkspace')]
    procedure DirtyDocumentWithPartsSavesEditBeforeAction()
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Action Host";
    begin
        Initialize(Header, 3);
        Host.OpenEdit();
        Host.GoToRecord(Header);
        Host.Description.SetValue('Pending client edit');
        Host.WriteWithModal.Invoke();
        Header.Get(3);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 2);
        Host.Close();
    end;

    [Test]
    procedure DocumentConstantLinkControl()
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc Constant Link";
    begin
        Initialize(Header, 12);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();
        Header.Get(12);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.SecondLines.LabelText.AssertEquals('Existing line');
        Host.Close();
    end;

    [Test]
    procedure DocumentChangedValueControl()
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc Changed Value";
    begin
        Initialize(Header, 12);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();
        Header.Get(12);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.SecondLines.LabelText.AssertEquals('Existing line');
        Host.Close();
    end;

    [ModalPageHandler]
    procedure CloseWorkspace(var Workspace: TestPage "Neutral Action Modal")
    begin
        Workspace.LabelText.AssertEquals('Existing line');
        Workspace.OK().Invoke();
    end;

    local procedure VerifySaved(var Header: Record "Neutral Action Header"; var Host: TestPage "Neutral Action Host")
    begin
        Header.Get(Header.Id);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Lines.LabelText.AssertEquals('Existing line');
        Host.Close();
    end;

    local procedure InitializeAlternate()
    var
        Head: Record "PAG Alternate Head";
        Line: Record "PAG Alternate Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
    end;

    local procedure InitializeLinked(var Header: Record "Action Header Row")
    var
        Link: Record "Action Link Row";
    begin
        Header.DeleteAll();
        Link.DeleteAll();
        Header.Id := 1;
        Header.Description := 'Original';
        Header.Insert();
        Link.Id := 1;
        Link.Code := 'RELATED';
        Link.Insert();
        Commit();
    end;

    local procedure Initialize(var Header: Record "Neutral Action Header"; Id: Integer)
    var
        Detail: Record "Neutral Action Detail";
        Derived: Record "PAG Doc Derived Detail";
        AlternateHead: Record "PAG Alternate Head";
        AlternateLine: Record "PAG Alternate Line";
    begin
        AlternateLine.DeleteAll();
        AlternateHead.DeleteAll();
        Derived.DeleteAll();
        Header.DeleteAll();
        Detail.DeleteAll();
        Header.Id := Id;
        Header.Description := 'Original';
        Header.Insert();
        Detail.Id := Id;
        Detail.LabelText := 'Existing line';
        Detail.Insert();
        Commit();
    end;
}

// local object: the assignment route of the NoParts Write Document is fixed at compile time.
page 55231 "PAG Doc NoParts Write"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
            action(AssignLink)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "PAG Doc Independent Writer";
                begin
                    Rec."Related Code" := 'LINKED';
                    Rec.TestField("Related Code", 'LINKED');
                    Worker.StoreHeader(Rec, false);
                end;
            }
            action(ValidateLink)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "PAG Doc Independent Writer";
                begin
                    Rec.Validate("Related Code", 'LINKED');
                    Rec.TestField("Related Code", 'LINKED');
                    Worker.StoreHeader(Rec, false);
                end;
            }
        }
    }
}

// local object: the assignment route of the Linked Write Document is fixed at compile time.
page 55232 "PAG Doc Linked Write"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
            action(AssignLink)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "PAG Doc Independent Writer";
                begin
                    Rec."Related Code" := 'LINKED';
                    Rec.TestField("Related Code", 'LINKED');
                    Worker.StoreHeader(Rec, false);
                end;
            }
            action(ValidateLink)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "PAG Doc Independent Writer";
                begin
                    Rec.Validate("Related Code", 'LINKED');
                    Rec.TestField("Related Code", 'LINKED');
                    Worker.StoreHeader(Rec, false);
                end;
            }
        }
    }
}

// local object: the layout of the Two Cards Document is fixed at compile time.
page 55233 "PAG Doc Two Cards"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Details1; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: the layout of the Seven Cards Document is fixed at compile time.
page 55234 "PAG Doc Seven Cards"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Details1; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Details2; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Details3; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Details4; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Details5; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Details6; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: the layout of the Nine Cards Document is fixed at compile time.
page 55235 "PAG Doc Nine Cards"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Details1; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Details2; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Details3; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Details4; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Details5; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Details6; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Details7; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Details8; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: the layout of the Only Card Document is fixed at compile time.
page 55236 "PAG Doc Only Card"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: the layout of the Three Lists Document is fixed at compile time.
page 55237 "PAG Doc Three Lists"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
            part(Lines1; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
            part(Lines2; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: the layout of the Hidden Card Document is fixed at compile time.
page 55238 "PAG Doc Hidden Card"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                Visible = ShowAdditional;
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
    var
        ShowAdditional: Boolean;
}

// local object: the list property of the Propagation Document is fixed at compile time.
page 55239 "PAG Doc Propagation"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
                UpdatePropagation = Both;
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: the list property of the ReadOnly Document is fixed at compile time.
page 55240 "PAG Doc ReadOnly"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
                Editable = false;
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: the list property of the Disabled Document is fixed at compile time.
page 55241 "PAG Doc Disabled"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
                Enabled = false;
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: the list property of the Sorted Document is fixed at compile time.
page 55242 "PAG Doc Sorted"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
                SubPageView = sorting(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: the non-key target of the Multiple Rows Document is fixed at compile time.
page 55243 "PAG Doc Multiple Rows"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = SequenceNo = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: vary the OtherPair link or view with the other mixed parts unchanged.
page 55244 "PAG Doc OtherPair"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
            part(Pair; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id), LinkText = field(Description);
            }
            part(Restricted; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id), LinkText = field(Description), LabelText = const('Absent');
            }
            part(Unlinked; "Neutral Doc Empty Lines") { }
        }
        area(FactBoxes)
        {
            part(Sorted; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
                SubPageView = sorting(Id);
            }
            part(Filtered; "Neutral Action Facts")
            {
                SubPageLink = LabelText = const('Absent'), Id = field(Id), SequenceNo = field(Saves);
            }
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Triple; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id), SequenceNo = field(Saves), LinkText = field(Description);
            }
            part(RestrictedLines; "Neutral Action Lines")
            {
                SubPageLink = SequenceNo = const(2), Id = field(Id), LabelText = const('Absent');
            }
            part(HiddenDetails; "Neutral Action Facts")
            {
                Visible = ShowAdditional;
                SubPageLink = Id = field(Id);
            }
            part(HiddenLines; "Neutral Doc Empty Lines") { Visible = ShowAdditional; }
            part(OtherHiddenLines; "Neutral Doc Empty Lines") { Visible = ShowAdditional; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Rec.Description := Rec.Description;
                    Worker.ChangeDocument(Rec, true);
                end;
            }
        }
    }

    var
        ShowAdditional: Boolean;
}

// local object: vary the OtherFilter link or view with the other mixed parts unchanged.
page 55245 "PAG Doc OtherFilter"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
            part(Pair; "Neutral Action Lines")
            {
                SubPageLink = SequenceNo = field(Saves), Id = field(Id);
            }
            part(Restricted; "Neutral Action Lines")
            {
                SubPageLink = SequenceNo = field(Saves), Id = field(Id), LabelText = const('Existing line');
            }
            part(Unlinked; "Neutral Doc Empty Lines") { }
        }
        area(FactBoxes)
        {
            part(Sorted; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
                SubPageView = sorting(Id);
            }
            part(Filtered; "Neutral Action Facts")
            {
                SubPageLink = LabelText = const('Existing line'), Id = field(Id), SequenceNo = field(Saves);
            }
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Triple; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id), SequenceNo = field(Saves), LinkText = field(Description);
            }
            part(RestrictedLines; "Neutral Action Lines")
            {
                SubPageLink = SequenceNo = const(2), Id = field(Id), LabelText = const('Existing line');
            }
            part(HiddenDetails; "Neutral Action Facts")
            {
                Visible = ShowAdditional;
                SubPageLink = Id = field(Id);
            }
            part(HiddenLines; "Neutral Doc Empty Lines") { Visible = ShowAdditional; }
            part(OtherHiddenLines; "Neutral Doc Empty Lines") { Visible = ShowAdditional; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Rec.Description := Rec.Description;
                    Worker.ChangeDocument(Rec, true);
                end;
            }
        }
    }

    var
        ShowAdditional: Boolean;
}

// local object: vary the OtherView link or view with the other mixed parts unchanged.
page 55246 "PAG Doc OtherView"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
            part(Pair; "Neutral Action Lines")
            {
                SubPageLink = SequenceNo = field(Saves), Id = field(Id);
            }
            part(Restricted; "Neutral Action Lines")
            {
                SubPageLink = SequenceNo = field(Saves), Id = field(Id), LabelText = const('Absent');
            }
            part(Unlinked; "Neutral Doc Empty Lines") { }
        }
        area(FactBoxes)
        {
            part(Sorted; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
                SubPageView = sorting(Id) order(descending);
            }
            part(Filtered; "Neutral Action Facts")
            {
                SubPageLink = LabelText = const('Absent'), Id = field(Id), SequenceNo = field(Saves);
            }
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
            part(Triple; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id), SequenceNo = field(Saves), LinkText = field(Description);
            }
            part(RestrictedLines; "Neutral Action Lines")
            {
                SubPageLink = SequenceNo = const(2), Id = field(Id), LabelText = const('Absent');
            }
            part(HiddenDetails; "Neutral Action Facts")
            {
                Visible = ShowAdditional;
                SubPageLink = Id = field(Id);
            }
            part(HiddenLines; "Neutral Doc Empty Lines") { Visible = ShowAdditional; }
            part(OtherHiddenLines; "Neutral Doc Empty Lines") { Visible = ShowAdditional; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Rec.Description := Rec.Description;
                    Worker.ChangeDocument(Rec, true);
                end;
            }
        }
    }

    var
        ShowAdditional: Boolean;
}

// local object: the insert trigger sets the label observed through the linked part.
table 55248 "PAG Doc Derived Detail"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; LabelText; Text[30]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnInsert()
    begin
        LabelText := 'Derived line';
    end;
}

// local object: isolate SourceTableView on a single list.
page 55249 "PAG Doc SourceView Line"
{
    PageType = ListPart;
    SourceTable = "Neutral Action Detail";
    ApplicationArea = All;
    SourceTableView = sorting(Id);

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LabelText; Rec.LabelText) { }
            }
        }
    }
}

// local object: the part type of the SourceView Document is fixed at compile time.
page 55250 "PAG Doc SourceView"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "PAG Doc SourceView Line")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: isolate OnAfterGetRecord on a single list.
page 55251 "PAG Doc AfterGet Line"
{
    PageType = ListPart;
    SourceTable = "Neutral Action Detail";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LabelText; Rec.LabelText) { }
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Header: Record "Neutral Action Header";
    begin
        if Rec.Id <> 0 then
            Header.Get(Rec.Id);
    end;
}

// local object: the part type of the AfterGet Document is fixed at compile time.
page 55252 "PAG Doc AfterGet"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "PAG Doc AfterGet Line")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: isolate OnAfterGetCurrRecord on a single list.
page 55253 "PAG Doc AfterCurrent Line"
{
    PageType = ListPart;
    SourceTable = "Neutral Action Detail";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LabelText; Rec.LabelText) { }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Header: Record "Neutral Action Header";
    begin
        if Rec.Id <> 0 then
            Header.Get(Rec.Id);
    end;
}

// local object: the part type of the AfterCurrent Document is fixed at compile time.
page 55254 "PAG Doc AfterCurrent"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "PAG Doc AfterCurrent Line")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: isolate a page extension on a single list.
page 55255 "PAG Doc Extended Line"
{
    PageType = ListPart;
    SourceTable = "Neutral Action Detail";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LabelText; Rec.LabelText) { }
            }
        }
    }
}

// local object: add a bound field on this list alone.
pageextension 55256 "PAG Doc Part Line Ext" extends "PAG Doc Extended Line"
{
    layout
    {
        addlast(Lines)
        {
            field(SequenceNo; Rec.SequenceNo) { ApplicationArea = All; }
        }
    }
}

// local object: the part type of the Extended Document is fixed at compile time.
page 55257 "PAG Doc Extended"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "PAG Doc Extended Line")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: isolate a page event subscriber on a single list.
page 55258 "PAG Doc Subscribed Line"
{
    PageType = ListPart;
    SourceTable = "Neutral Action Detail";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LabelText; Rec.LabelText) { }
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Header: Record "Neutral Action Header";
    begin
        if Rec.Id <> 0 then
            Header.Get(Rec.Id);
    end;
}

// local object: only this list dispatches the subscriber.
codeunit 55259 "PAG Doc Part Read"
{
    [EventSubscriber(ObjectType::Page, Page::"PAG Doc Subscribed Line", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure ReadHeader(var Rec: Record "Neutral Action Detail")
    var
        Header: Record "Neutral Action Header";
    begin
        if Rec.Id <> 0 then
            Header.Get(Rec.Id);
    end;
}

// local object: the part type of the Subscribed Document is fixed at compile time.
page 55260 "PAG Doc Subscribed"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "PAG Doc Subscribed Line")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: isolate an insert trigger on the part table on a single list.
page 55261 "PAG Doc Derived Line"
{
    PageType = ListPart;
    SourceTable = "PAG Doc Derived Detail";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LabelText; Rec.LabelText) { }
            }
        }
    }
}

// local object: the part type of the Derived Document is fixed at compile time.
page 55262 "PAG Doc Derived"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "PAG Doc Derived Line")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: commit through a second buffer without calculating or assigning the page field.
codeunit 55263 "PAG Doc Independent Writer"
{
    procedure StoreHeader(var Host: Record "Neutral Action Header"; ShowModal: Boolean)
    var
        Writer: Record "Neutral Action Header";
        Detail: Record "Neutral Action Detail";
        Workspace: Page "Neutral Action Modal";
    begin
        Commit();
        if ShowModal then begin
            Detail.SetRange(Id, Host.Id);
            Workspace.SetTableView(Detail);
            Workspace.RunModal();
        end;
        Writer.Get(Host.Id);
        Writer.Description := 'Stored by action';
        Writer.Modify(true);
        Commit();
    end;
}

table 55264 "Action Header Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Description; Text[50]) { }
        field(3; "Linked Code"; Code[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("Action Link Row".Code where(Id = field(Id)));
        }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 55265 "Action Link Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Code; Code[20]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// local object: isolate a linked list on the original header without the save counter.
page 55266 "PAG Direct Linked Document"
{
    PageType = Document;
    SourceTable = "Action Header Row";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Links; "PAG Direct Code Part")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }
}

// local object: the triggering action is supplied by a page extension.
pageextension 55267 "PAG Direct Linked Ext" extends "PAG Direct Linked Document"
{
    actions
    {
        addlast(Processing)
        {
            action(CalculateAndWrite)
            {
                trigger OnAction()
                begin
                    Rec.CalcFields("Linked Code");
                    Rec.TestField("Linked Code", 'RELATED');
                    WriteCommittedDescription(Rec.Id);
                end;
            }
        }
    }

    local procedure WriteCommittedDescription(Id: Integer)
    var
        Header: Record "Action Header Row";
    begin
        Header.Get(Id);
        Header.Description := 'Written by action';
        Header.Modify(true);
        Commit();
    end;
}

// local object: expose the Code field from the table read by the lookup.
page 55268 "PAG Direct Code Part"
{
    PageType = ListPart;
    SourceTable = "Action Link Row";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Code; Rec.Code) { }
            }
        }
    }
}

// local object: isolate the Bound host property or callback on a linked Document.
page 55269 "PAG Doc Host Bound"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Linked; Rec."Related Code") { Editable = false; }
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
            action(AssignLink)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "PAG Doc Independent Writer";
                begin
                    Rec."Related Code" := 'LINKED';
                    Rec.TestField("Related Code", 'LINKED');
                    Worker.StoreHeader(Rec, false);
                end;
            }
        }
    }
}

// local object: isolate the ReadRow host property or callback on a linked Document.
page 55270 "PAG Doc Host ReadRow"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Detail: Record "Neutral Action Detail";
    begin
        if Rec.Id <> 0 then
            Detail.Get(Rec.Id);
    end;
}

// local object: isolate the ReadCurrent host property or callback on a linked Document.
page 55271 "PAG Doc Host ReadCurrent"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Detail: Record "Neutral Action Detail";
    begin
        if Rec.Id <> 0 then
            Detail.Get(Rec.Id);
    end;
}

// local object: isolate the HostView host property or callback on a linked Document.
page 55272 "PAG Doc Host HostView"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    SourceTableView = sorting(Id);

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: isolate the Extension host property or callback on a linked Document.
page 55273 "PAG Doc Host Extension"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }
}

// local object: this extension alone reads the detail in the host row trigger.
pageextension 55274 "PAG Doc Host Read Ext" extends "PAG Doc Host Extension"
{
    trigger OnAfterGetRecord()
    var
        Detail: Record "Neutral Action Detail";
    begin
        if Rec.Id <> 0 then
            Detail.Get(Rec.Id);
    end;
}

// local object: isolate the Subscriber host property or callback on a linked Document.
page 55275 "PAG Doc Host Subscriber"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Details; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Worker: Codeunit "Neutral Action Worker";
                begin
                    Worker.ChangeDocument(Rec, false);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Detail: Record "Neutral Action Detail";
    begin
        if Rec.Id <> 0 then
            Detail.Get(Rec.Id);
    end;
}

// local object: only the subscribed host has this extra read on the page event.
codeunit 55276 "PAG Doc Host Read Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"PAG Doc Host Subscriber", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure ReadDetail(var Rec: Record "Neutral Action Header")
    var
        Detail: Record "Neutral Action Detail";
    begin
        if Rec.Id <> 0 then
            Detail.Get(Rec.Id);
    end;
}

// local object: a second schema changes names, field numbers and classification while retaining key and trigger behavior.
table 55277 "PAG Alternate Head"
{
    DataClassification = CustomerContent;

    fields
    {
        field(11; Number; Integer) { }
        field(12; Narrative; Text[50]) { }
        field(13; Revisions; Integer) { }
        field(14; "Reference"; Code[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("PAG Alternate Line"."Reference" where(Number = field(Number)));
        }
    }

    keys { key(PK; Number) { Clustered = true; } }

    trigger OnModify()
    begin
        Revisions += 1;
    end;
}

table 55278 "PAG Alternate Line"
{
    DataClassification = CustomerContent;

    fields
    {
        field(11; Number; Integer) { }
        field(12; "Reference"; Code[20]) { }
        field(13; DisplayText; Text[30]) { }
        field(14; Ranking; Integer) { }
        field(15; RelationText; Text[50]) { }
    }

    keys { key(PK; Number) { Clustered = true; } }
}

page 55279 "PAG Alternate Lines"
{
    PageType = ListPart;
    SourceTable = "PAG Alternate Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(DisplayText; Rec.DisplayText) { }
            }
        }
    }
}

page 55280 "PAG Alternate Document"
{
    PageType = Document;
    SourceTable = "PAG Alternate Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Number; Rec.Number) { }
                field(Narrative; Rec.Narrative) { }
            }
            part(Lines; "PAG Alternate Lines")
            {
                SubPageLink = Number = field(Number);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Writer: Record "PAG Alternate Head";
                begin
                    Rec.CalcFields("Reference");
                    Rec.TestField("Reference", 'SECOND');
                    Writer.Get(Rec.Number);
                    Writer.Narrative := 'Changed';
                    Writer.Modify(true);
                    Commit();
                end;
            }
        }
    }
}
