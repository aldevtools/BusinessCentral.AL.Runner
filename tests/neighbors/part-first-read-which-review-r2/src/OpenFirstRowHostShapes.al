// Which find a part gets at its first fill on a Document, a ListPlus and a Card whose OnAfterGetRecord asks the part's
// CurrPage.Update(false): per part layout, and with a system part or a control add-in on the host.
// Each test opens its host, closes it, clears the log and opens it again; it states the part's log of both opens.
codeunit 80943 "LT PHS Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LT PHS Log";

    // The part's trace when BC asks '=>' once and reads all its rows.
    local procedure Forward(): Text
    begin
        exit('F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
    end;

    // The same on a Card whose OnAfterGetRecord asks the part to update: one trace per fill.
    local procedure UpdatedForward(): Text
    begin
        exit('P:Update;' + Forward() + Forward());
    end;

    // A part with no repeater: BC asks '=' and reads the one row.
    local procedure Equal(): Text
    begin
        exit('F:==Yes;R:R1;');
    end;

    local procedure UpdatedEqual(): Text
    begin
        exit('P:Update;' + Equal() + Equal());
    end;

    // Expected is the trace of one open; both opens give it.
    local procedure Check(Expected: Text; First: Text; Second: Text)
    var
        Actual: Text;
    begin
        Actual := First + ' | ' + Second;
        if Actual <> Expected + ' | ' + Expected then
            Error('CELL [%1]', Actual);
    end;

    [Test]
    procedure Document_PlainPart()
    var
        H: TestPage "LT PHS Doc Plain";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure Document_NoRepeaterPart()
    var
        H: TestPage "LT PHS Doc NoRep";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Equal(),First, Log.Take());
    end;

    [Test]
    procedure Document_HiddenFieldPart()
    var
        H: TestPage "LT PHS Doc Hidden";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure Document_ExpressionPart()
    var
        H: TestPage "LT PHS Doc Expr";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure Document_FieldTriggerPart()
    var
        H: TestPage "LT PHS Doc Trigger";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure Document_OpenUpdatePart()
    var
        H: TestPage "LT PHS Doc OpenUpd";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure Document_SystemPart()
    var
        H: TestPage "LT PHS Doc Notes";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure Document_ControlAddin()
    var
        H: TestPage "LT PHS Doc Addin";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure Document_OpenUpdateTruePart()
    var
        H: TestPage "LT PHS Doc UpdTrue";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure Document_OpenSaveRecordPart()
    var
        H: TestPage "LT PHS Doc Saves";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure ListPlus_PlainPart()
    var
        H: TestPage "LT PHS Plus Plain";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure ListPlus_NoRepeaterPart()
    var
        H: TestPage "LT PHS Plus NoRep";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Equal(),First, Log.Take());
    end;

    [Test]
    procedure ListPlus_HiddenFieldPart()
    var
        H: TestPage "LT PHS Plus Hidden";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure ListPlus_ExpressionPart()
    var
        H: TestPage "LT PHS Plus Expr";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure ListPlus_FieldTriggerPart()
    var
        H: TestPage "LT PHS Plus Trigger";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure ListPlus_OpenUpdatePart()
    var
        H: TestPage "LT PHS Plus OpenUpd";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure ListPlus_SystemPart()
    var
        H: TestPage "LT PHS Plus Notes";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure ListPlus_ControlAddin()
    var
        H: TestPage "LT PHS Plus Addin";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure UpdateCard_PlainPart()
    var
        H: TestPage "LT PHS Card Plain";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(UpdatedForward(),First, Log.Take());
    end;

    [Test]
    procedure UpdateCard_NoRepeaterPart()
    var
        H: TestPage "LT PHS Card NoRep";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(UpdatedEqual(),First, Log.Take());
    end;

    [Test]
    procedure UpdateCard_HiddenFieldPart()
    var
        H: TestPage "LT PHS Card Hidden";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(UpdatedForward(),First, Log.Take());
    end;

    [Test]
    procedure UpdateCard_ExpressionPart()
    var
        H: TestPage "LT PHS Card Expr";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(UpdatedForward(),First, Log.Take());
    end;

    [Test]
    procedure UpdateCard_FieldTriggerPart()
    var
        H: TestPage "LT PHS Card Trigger";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(UpdatedForward(),First, Log.Take());
    end;

    [Test]
    procedure UpdateCard_OpenUpdatePart()
    var
        H: TestPage "LT PHS Card OpenUpd";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(UpdatedForward(),First, Log.Take());
    end;

    [Test]
    procedure UpdateCard_SystemPart()
    var
        H: TestPage "LT PHS Card Notes";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(UpdatedForward(),First, Log.Take());
    end;

    [Test]
    procedure UpdateCard_ControlAddin()
    var
        H: TestPage "LT PHS Card Addin";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(UpdatedForward(),First, Log.Take());
    end;

    [Test]
    procedure Document_ManyNonParts()
    var
        H: TestPage "LT PHS Doc Many";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure ListPlus_ManyNonParts()
    var
        H: TestPage "LT PHS Plus Many";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(Forward(), First, Log.Take());
    end;

    [Test]
    procedure UpdateCard_ManyNonParts()
    var
        H: TestPage "LT PHS Card Many";
        First: Text;
    begin
        Log.Clear();
        H.OpenView();
        H.Close();
        First := Log.Take();
        H.OpenView();
        Check(UpdatedForward(),First, Log.Take());
    end;
}

page 80904 "LT PHS Doc Many"
{
    PageType = Document;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            usercontrol(Addin; "LT PHS Addin") { ApplicationArea = All; }
            part(Lines; "LT PHS Plain Part") { ApplicationArea = All; }
            usercontrol(Addin2; "LT PHS Addin") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            systempart(Notes; Notes) { ApplicationArea = All; }
            systempart(Links; Links) { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            customaction(Flow) { CustomActionType = FlowTemplateGallery; FlowTemplateCategoryName = 'LT'; ApplicationArea = All; }
            fileuploadaction(Upload)
            {
                ApplicationArea = All;

                trigger OnAction(Files: List of [FileUpload])
                begin
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80905 "LT PHS Plus Many"
{
    PageType = ListPlus;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            usercontrol(Addin; "LT PHS Addin") { ApplicationArea = All; }
            part(Lines; "LT PHS Plain Part") { ApplicationArea = All; }
            usercontrol(Addin2; "LT PHS Addin") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            systempart(Notes; Notes) { ApplicationArea = All; }
            systempart(Links; Links) { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            customaction(Flow) { CustomActionType = FlowTemplateGallery; FlowTemplateCategoryName = 'LT'; ApplicationArea = All; }
            fileuploadaction(Upload)
            {
                ApplicationArea = All;

                trigger OnAction(Files: List of [FileUpload])
                begin
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80906 "LT PHS Card Many"
{
    PageType = Card;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            usercontrol(Addin; "LT PHS Addin") { ApplicationArea = All; }
            part(Lines; "LT PHS Plain Part") { ApplicationArea = All; }
            usercontrol(Addin2; "LT PHS Addin") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            systempart(Notes; Notes) { ApplicationArea = All; }
            systempart(Links; Links) { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            customaction(Flow) { CustomActionType = FlowTemplateGallery; FlowTemplateCategoryName = 'LT'; ApplicationArea = All; }
            fileuploadaction(Upload)
            {
                ApplicationArea = All;

                trigger OnAction(Files: List of [FileUpload])
                begin
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskUpdate();
    end;
}

page 80880 "LT PHS Doc Plain"
{
    PageType = Document;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Plain Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80881 "LT PHS Doc NoRep"
{
    PageType = Document;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS NoRepeater Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80882 "LT PHS Doc Hidden"
{
    PageType = Document;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Hidden Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80883 "LT PHS Doc Expr"
{
    PageType = Document;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Expr Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80884 "LT PHS Doc Trigger"
{
    PageType = Document;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Trigger Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80885 "LT PHS Doc OpenUpd"
{
    PageType = Document;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS OpenUpdate Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80886 "LT PHS Doc Notes"
{
    PageType = Document;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Plain Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            systempart(Notes; Notes) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80887 "LT PHS Doc Addin"
{
    PageType = Document;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Plain Part") { ApplicationArea = All; }
            usercontrol(Addin; "LT PHS Addin") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80888 "LT PHS Plus Plain"
{
    PageType = ListPlus;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Plain Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80889 "LT PHS Plus NoRep"
{
    PageType = ListPlus;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS NoRepeater Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80890 "LT PHS Plus Hidden"
{
    PageType = ListPlus;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Hidden Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80891 "LT PHS Plus Expr"
{
    PageType = ListPlus;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Expr Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80892 "LT PHS Plus Trigger"
{
    PageType = ListPlus;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Trigger Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80893 "LT PHS Plus OpenUpd"
{
    PageType = ListPlus;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS OpenUpdate Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80894 "LT PHS Plus Notes"
{
    PageType = ListPlus;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Plain Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            systempart(Notes; Notes) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80895 "LT PHS Plus Addin"
{
    PageType = ListPlus;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Plain Part") { ApplicationArea = All; }
            usercontrol(Addin; "LT PHS Addin") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 80896 "LT PHS Card Plain"
{
    PageType = Card;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Plain Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskUpdate();
    end;
}

page 80897 "LT PHS Card NoRep"
{
    PageType = Card;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS NoRepeater Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskUpdate();
    end;
}

page 80898 "LT PHS Card Hidden"
{
    PageType = Card;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Hidden Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskUpdate();
    end;
}

page 80899 "LT PHS Card Expr"
{
    PageType = Card;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Expr Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskUpdate();
    end;
}

page 80900 "LT PHS Card Trigger"
{
    PageType = Card;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Trigger Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskUpdate();
    end;
}

page 80901 "LT PHS Card OpenUpd"
{
    PageType = Card;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS OpenUpdate Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskUpdate();
    end;
}

page 80902 "LT PHS Card Notes"
{
    PageType = Card;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Plain Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            systempart(Notes; Notes) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskUpdate();
    end;
}

page 80903 "LT PHS Card Addin"
{
    PageType = Card;
    SourceTable = "LT PHS Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "LT PHS Plain Part") { ApplicationArea = All; }
            usercontrol(Addin; "LT PHS Addin") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskUpdate();
    end;
}
