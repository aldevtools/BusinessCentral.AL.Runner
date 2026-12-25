table 79930 "NSS Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Note; Text[100]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 79930 "NSS Part"
{
    PageType = CardPart;
    Editable = false;

    layout
    {
        area(Content)
        {
            field(Shown; Shown) { ApplicationArea = All; }
        }
    }

    var
        Shown: Text;

    procedure SetShown(Value: Text)
    begin
        Shown := Value;
    end;

    procedure SetShownAndUpdate(Value: Text)
    begin
        Shown := Value;
        CurrPage.Update(false);
    end;
}

page 79931 "NSS Row Part"
{
    PageType = CardPart;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
    }
}

page 79932 "NSS Document"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79933 "NSS Card"
{
    PageType = Card;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79934 "NSS List"
{
    PageType = List;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79935 "NSS ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79936 "NSS Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79937 "NSS Document Upd"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShownAndUpdate(Rec.Note);
    end;
}

page 79938 "NSS Document AGR"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Msg.Page.SetShownAndUpdate(Rec.Note);
    end;
}

page 79939 "NSS Doc Saves"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.SaveRecord();
    end;
}

page 79941 "NSS Doc Updates"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Update(false);
    end;
}

page 79942 "NSS Doc Modifies"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        exit(true);
    end;
}

page 79943 "NSS Doc Sets"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Mark)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Msg.Page.SetShown('A');
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79944 "NSS Doc Sets After Update"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShownAndUpdate(Rec.Note);
        CurrPage.Msg.Page.SetShown(Rec.Note + 'b');
    end;
}

page 79945 "NSS Doc Fails"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Fail)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Msg.Page.SetShown('F');
                    Error('no');
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79946 "NSS Doc Finds"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        CurrPage.Update(false);
        exit(Rec.Find(Which));
    end;
}

table 79947 "NSS Ext Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Note; Text[100]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

tableextension 79948 "NSS Ext Row Ext" extends "NSS Ext Row"
{
    trigger OnAfterModify()
    begin
    end;
}

page 79949 "NSS Doc Ext Writes"
{
    PageType = Document;
    SourceTable = "NSS Ext Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79950 "NSS Types Part"
{
    PageType = CardPart;
    Editable = false;

    layout
    {
        area(Content)
        {
            field(CodeShown; CodeShown) { ApplicationArea = All; }
            field(DateShown; DateShown) { ApplicationArea = All; }
            field(OptionShown; OptionShown) { ApplicationArea = All; }
            field(ElementShown; Elements[2]) { ApplicationArea = All; }
        }
    }

    var
        CodeShown: Code[20];
        DateShown: Date;
        OptionShown: Option Zero,One,Two,Three;
        Elements: array[2] of Text;

    procedure SetShown(Value: Text; Number: Integer)
    begin
        CodeShown := Value;
        DateShown := DMY2Date(Number, 3, 2020);
        OptionShown := Number;
        Elements[2] := Value;
    end;
}

page 79951 "NSS Types Document"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Types Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note, Rec."No.");
    end;
}

table 79952 "NSS Seeded Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Note; Text[100]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 79953 "NSS Seed"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "NSS Seeded Row";
        Number: Integer;
    begin
        for Number := 1 to 3 do begin
            Row."No." := Number;
            Row.Note := 'R' + Format(Number);
            Row.Insert();
        end;
    end;
}

// A Global Triggers subscriber that leaves modify off.
codeunit 79954 "NSS Global Setup"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"NSS Modify Row" then
            OnDatabaseModify := true;
    end;
}

page 79955 "NSS Doc Seeded"
{
    PageType = Document;
    SourceTable = "NSS Seeded Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

table 79956 "NSS Modify Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Note; Text[100]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 79957 "NSS Doc Modify On"
{
    PageType = Document;
    SourceTable = "NSS Modify Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79958 "NSS Editable Part"
{
    PageType = CardPart;

    layout
    {
        area(Content)
        {
            field(Shown; Shown) { ApplicationArea = All; }
        }
    }

    var
        Shown: Text;

    procedure SetShown(Value: Text)
    begin
        Shown := Value;
    end;
}

page 79959 "NSS Doc Editable Part"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Editable Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79960 "NSS Doc Content Part"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
        area(Content)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79961 "NSS Doc Saving Update"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
        CurrPage.Update(true);
    end;
}

page 79962 "NSS Doc Shows Part"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; Visible = ShowPart; }
        }
    }

    var
        ShowPart: Boolean;

    trigger OnAfterGetCurrRecord()
    begin
        ShowPart := Rec."No." > 1;
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79963 "NSS Doc Hides Part"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Part") { ApplicationArea = All; Visible = ShowPart; }
        }
    }

    var
        ShowPart: Boolean;

    trigger OnOpenPage()
    begin
        ShowPart := true;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        ShowPart := Rec."No." = 1;
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79964 "NSS Doc Hides Group"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            group(Around)
            {
                Visible = ShowGroup;
                part(Msg; "NSS Part") { ApplicationArea = All; }
            }
        }
    }

    var
        ShowGroup: Boolean;

    trigger OnOpenPage()
    begin
        ShowGroup := true;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        ShowGroup := Rec."No." = 1;
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79965 "NSS Hiding Field Part"
{
    PageType = CardPart;
    Editable = false;

    layout
    {
        area(Content)
        {
            field(Shown; Shown) { ApplicationArea = All; Visible = ShowField; }
        }
    }

    var
        Shown: Text;
        ShowField: Boolean;

    procedure SetShown(Value: Text; Show: Boolean)
    begin
        Shown := Value;
        ShowField := Show;
    end;
}

page 79966 "NSS Doc Hides Field"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Hiding Field Part") { ApplicationArea = All; }
        }
    }

    var
        Unused: Boolean;

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note, Rec."No." = 1);
    end;
}

page 79967 "NSS Hiding Group Part"
{
    PageType = CardPart;
    Editable = false;

    layout
    {
        area(Content)
        {
            group(Around)
            {
                Visible = ShowGroup;
                field(Shown; Shown) { ApplicationArea = All; }
            }
        }
    }

    var
        Shown: Text;
        ShowGroup: Boolean;

    procedure SetShown(Value: Text; Show: Boolean)
    begin
        Shown := Value;
        ShowGroup := Show;
    end;
}

page 79968 "NSS Doc Hides Inner Group"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Msg; "NSS Hiding Group Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note, Rec."No." = 1);
    end;
}
