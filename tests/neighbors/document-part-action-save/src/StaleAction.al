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
        }
    }

    var
        ShowAdditional: Boolean;
}

page 55228 "Neutral Doc Third List"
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
            part(ThirdLines; "Neutral Action Lines") { SubPageLink = Id = field(Id); }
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
    procedure DocumentOneCardPartKeepsCommittedWrite()
    // CLAIM: The One Fact Document keeps the worker's single write and refreshes the header.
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
    procedure DocumentTwoListPartsKeepsCommittedWrite()
    // CLAIM: The Two Lists Document keeps the worker's single write and refreshes the header.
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
    procedure DocumentNonKeyLinkKeepsCommittedWrite()
    // CLAIM: The Other Link Document keeps the worker's single write and refreshes the header.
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
    procedure DocumentSameTableListKeepsCommittedWrite()
    // CLAIM: The Header Link Document keeps the worker's single write and refreshes the header.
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
    procedure DocumentNoCardPartsKeepsCommittedWrite()
    // CLAIM: The List Only Document keeps the worker's single write and refreshes the header.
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
    procedure DocumentEmptyListKeepsCommittedWrite()
    // CLAIM: The Other Link Document keeps the worker's single write and refreshes the header.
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
    procedure DocumentRestoredCounterKeepsCommittedWrite()
    // CLAIM: The One Fact Document keeps the worker's single write and refreshes the header.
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
    procedure DocumentMixedPartsKeepsCommittedWrite()
    // CLAIM: Mixed field links, constant filters and hidden parts do not cause a second save after a modal.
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
    procedure DocumentThirdListControl()
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Doc Third List";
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

    local procedure Initialize(var Header: Record "Neutral Action Header"; Id: Integer)
    var
        Detail: Record "Neutral Action Detail";
    begin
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
