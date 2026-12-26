
// A host move that keeps the part's link value (al-runner issue 11649): two rows of one customer.
table 79950 "NSP Cust Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Message; Text[100]) { }
        field(3; Cust; Code[20]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 79960 "NSP Cust Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Message; Text[100]) { }
        field(3; Cust; Code[20]) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

codeunit 79951 "NSP Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry;
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

page 79952 "NSP Cust Lines"
{
    PageType = ListPart;
    SourceTable = "NSP Cust Line";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(RowMessage; Rec.Message) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('L;');
    end;

    var
        Log: Codeunit "NSP Log";
}

page 79953 "NSP Cust Box"
{
    PageType = ListPart;
    SourceTable = "NSP Cust Line";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(RowMessage; Rec.Message) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('B;');
    end;

    var
        Log: Codeunit "NSP Log";
}

page 79954 "NSP Cust Proc Lines"
{
    PageType = ListPart;
    SourceTable = "NSP Cust Line";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(RowMessage; Rec.Message) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('L;');
    end;

    procedure Unused()
    begin
    end;

    var
        Log: Codeunit "NSP Log";
}

page 79955 "NSP Cust Doc"
{
    PageType = Document;
    SourceTable = "NSP Cust Row";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NSP Cust Lines")
            {
                ApplicationArea = All;
                SubPageLink = Cust = field(Cust);
            }
        }
        area(FactBoxes)
        {
            part(Box; "NSP Cust Box")
            {
                ApplicationArea = All;
                SubPageLink = Cust = field(Cust);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(MoveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Next();
                end;
            }
            action(Noop)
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
    end;
}

pageextension 79956 "NSP Cust Doc Ext" extends "NSP Cust Doc"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(Added; "NSP Message Part")
            {
                ApplicationArea = All;
                Visible = ShowPart;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        ShowPart := true;
        CurrPage.Added.Page.SetMessage(Rec.Message);
    end;

    var
        ShowPart: Boolean;
}

page 79957 "NSP Cust Proc Doc"
{
    PageType = Document;
    SourceTable = "NSP Cust Row";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NSP Cust Proc Lines")
            {
                ApplicationArea = All;
                SubPageLink = Cust = field(Cust);
            }
        }
        area(FactBoxes)
        {
            part(Box; "NSP Cust Box")
            {
                ApplicationArea = All;
                SubPageLink = Cust = field(Cust);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Noop)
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
    end;
}

pageextension 79958 "NSP Cust Proc Doc Ext" extends "NSP Cust Proc Doc"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(Added; "NSP Message Part")
            {
                ApplicationArea = All;
                Visible = ShowPart;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        ShowPart := true;
        CurrPage.Added.Page.SetMessage(Rec.Message);
    end;

    var
        ShowPart: Boolean;
}

codeunit 79959 "NSP Cust Triggers"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SameCustomer_PartsNotRead()
    var
        Row: Record "NSP Cust Row";
        Check: Codeunit "NSP Check";
        Log: Codeunit "NSP Log";
        Doc: TestPage "NSP Cust Doc";
    begin
        Seed();
        Doc.OpenEdit();
        Log.Take();
        Row.Get('R2');
        Doc.GoToRecord(Row);
        Check.Expect(Log.Take(), '');
        Doc.Noop.Invoke();
        Check.Expect(Doc.Added.MessageText.Value(), 'Hello from R2');
        Doc.Close();
    end;

    [Test]
    procedure SameCustomer_PartWithProcedure()
    var
        Row: Record "NSP Cust Row";
        Check: Codeunit "NSP Check";
        Log: Codeunit "NSP Log";
        Doc: TestPage "NSP Cust Proc Doc";
    begin
        Seed();
        Doc.OpenEdit();
        Log.Take();
        Row.Get('R2');
        Doc.GoToRecord(Row);
        Check.Expect(Log.Take(), 'L;');
        Doc.Noop.Invoke();
        Check.Expect(Doc.Added.MessageText.Value(), 'Hello from R2');
        Doc.Close();
    end;

    [Test]
    procedure SameCustomer_HostLast()
    var
        Check: Codeunit "NSP Check";
        Log: Codeunit "NSP Log";
        Doc: TestPage "NSP Cust Doc";
    begin
        Seed();
        Doc.OpenEdit();
        Log.Take();
        Doc.Last();
        Check.Expect(Log.Take(), 'L;B;');
        Doc.Noop.Invoke();
        Check.Expect(Doc.Added.MessageText.Value(), 'Hello from R2');
        Doc.Close();
    end;

    [Test]
    procedure SameCustomer_HostFilter()
    var
        Check: Codeunit "NSP Check";
        Log: Codeunit "NSP Log";
        Doc: TestPage "NSP Cust Doc";
    begin
        Seed();
        Doc.OpenEdit();
        Log.Take();
        Doc.Filter.SetFilter("No.", 'R2');
        Check.Expect(Log.Take(), 'L;B;');
        Doc.Noop.Invoke();
        Check.Expect(Doc.Added.MessageText.Value(), 'Hello from R2');
        Doc.Close();
    end;

    [Test]
    procedure SameCustomer_ActionMovesRec()
    var
        Check: Codeunit "NSP Check";
        Log: Codeunit "NSP Log";
        Doc: TestPage "NSP Cust Doc";
    begin
        Seed();
        Doc.OpenEdit();
        Log.Take();
        Doc.MoveRec.Invoke();
        Check.Expect(Doc.Added.MessageText.Value(), 'Hello from R2');
        Doc.Close();
    end;

    // Two rows of one customer, which has one line.
    local procedure Seed()
    var
        Row: Record "NSP Cust Row";
        Line: Record "NSP Cust Line";
    begin
        Line.DeleteAll();
        Line."Line No." := 1;
        Line.Cust := 'C1';
        Line.Insert();
        Row.DeleteAll();
        Row."No." := 'R1';
        Row.Message := 'Hello from R1';
        Row.Cust := 'C1';
        Row.Insert();
        Row."No." := 'R2';
        Row.Message := 'Hello from R2';
        Row.Cust := 'C1';
        Row.Insert();
    end;
}

// A host without a source table with a part linked by a constant: it reads as on main.
page 79961 "NSP Const Card"
{
    PageType = Card;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(Lines; "NSP Cust Lines")
            {
                ApplicationArea = All;
                SubPageLink = Cust = const('C1');
            }
        }
    }
}

codeunit 79962 "NSP Const Card Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SourcelessHostWithConstLink()
    var
        Card: TestPage "NSP Const Card";
    begin
        Card.OpenEdit();
        Card.Close();
    end;
}
