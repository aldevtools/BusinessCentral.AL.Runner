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
