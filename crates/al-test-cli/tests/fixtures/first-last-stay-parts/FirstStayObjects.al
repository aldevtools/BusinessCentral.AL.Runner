table 62540 "NB FS Parent"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Code"; Code[20]) { }
        field(3; Name; Text[50]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 62541 "NB FS Child"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Parent Entry No."; Integer) { }
        field(3; "Code"; Code[20]) { }
        field(4; Name; Text[50]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 62542 "NB FS Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        Counter: Integer;
        Armed: Boolean;

    procedure Arm()
    begin
        Armed := true;
    end;

    procedure TakeArmed(): Boolean
    var
        Result: Boolean;
    begin
        Result := Armed;
        Armed := false;
        exit(Result);
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Entries := '';
        exit(Result);
    end;

    procedure Reset()
    begin
        Entries := '';
        Counter := 0;
        Armed := false;
    end;

    procedure Tick(): Integer
    begin
        Counter += 1;
        exit(Counter);
    end;
}

codeunit 62555 "NB FS Data"
{
    procedure Seed()
    var
        Parent: Record "NB FS Parent";
        Child: Record "NB FS Child";
        Log: Codeunit "NB FS Log";
        I: Integer;
        J: Integer;
    begin
        Parent.DeleteAll();
        Child.DeleteAll();
        Log.Reset();
        for I := 1 to 3 do begin
            Parent.Init();
            Parent."Entry No." := I;
            Parent."Code" := 'P' + Format(I);
            Parent.Insert();
            for J := 1 to 2 do begin
                Child.Init();
                Child."Entry No." := 10 * I + J;
                Child."Parent Entry No." := I;
                Child."Code" := 'C' + Format(10 * I + J);
                Child.Insert();
            end;
        end;
    end;

    procedure KeepFirstParent()
    var
        Parent: Record "NB FS Parent";
        Child: Record "NB FS Child";
    begin
        Parent.SetFilter("Entry No.", '>1');
        Parent.DeleteAll();
        Child.SetFilter("Parent Entry No.", '>1');
        Child.DeleteAll();
    end;

    procedure EmptyFirstParent()
    var
        Child: Record "NB FS Child";
    begin
        Child.SetRange("Parent Entry No.", 1);
        Child.DeleteAll();
    end;
}

page 62543 "NB FS Info"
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
        Log: Codeunit "NB FS Log";
        Shown: Text;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('S.AGCR');
    end;
}

page 62544 "NB FS Lines"
{
    PageType = ListPart;
    SourceTable = "NB FS Child";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ChildNo; Rec."Entry No.") { ApplicationArea = All; }
                field(ChildCode; Rec."Code") { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NB FS Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('L.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('L.AGCR' + Format(Rec."Entry No."));
    end;
}

page 62545 "NB FS Find Lines"
{
    PageType = ListPart;
    SourceTable = "NB FS Child";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ChildNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NB FS Log";

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('F.Find');
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('F.AGR' + Format(Rec."Entry No."));
    end;
}

page 62546 "NB FS List"
{
    PageType = List;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB FS Info") { ApplicationArea = All; }
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }

    var
        Log: Codeunit "NB FS Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;
}

page 62547 "NB FS Card"
{
    PageType = Card;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB FS Info") { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "NB FS Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;
}

page 62548 "NB FS Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB FS Info") { ApplicationArea = All; }
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }
}

// A Worksheet that allows no insert, so it shows no new line, over parts that run code.
page 62567 "NB FS Closed Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB FS Parent";
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }
}

page 62549 "NB FS Filter Link List"
{
    PageType = List;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No."), "Code" = filter('C*');
            }
        }
    }
}

page 62550 "NB FS Find Part List"
{
    PageType = List;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Found; "NB FS Find Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }
}

page 62551 "NB FS Link Change Card"
{
    PageType = Card;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }

    var
        Log: Codeunit "NB FS Log";

    trigger OnAfterGetRecord()
    begin
        // Each read gives the row another Code, a value the part's link reads.
        Rec."Code" := 'R' + Format(Log.Tick());
    end;
}

page 62552 "NB FS Plain List"
{
    PageType = List;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NB FS Log";

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;
}

table 62556 "NB FS Setting"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Primary Key"; Code[10]) { }
        field(2; "Parent No."; Integer) { }
    }

    keys
    {
        key(PK; "Primary Key") { Clustered = true; }
    }
}

page 62557 "NB FS Parent Lookup"
{
    PageType = List;
    SourceTable = "NB FS Parent";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }
}

page 62558 "NB FS Other Part"
{
    PageType = ListPart;
    SourceTable = "NB FS Parent";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(OtherNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NB FS Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('O.AGR' + Format(Rec."Entry No."));
    end;
}

// A field whose lookup updates the page, an unlinked ListPart and a linked one: Next on the unlinked part after the lookup makes
// the host read the row of that part.
page 62559 "NB FS Follow List"
{
    PageType = List;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(PickedNo; Setting."Parent No.")
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    var
                        Parent: Record "NB FS Parent";
                    begin
                        if Page.RunModal(Page::"NB FS Parent Lookup", Parent) <> Action::LookupOK then
                            exit(false);
                        Text := Format(Parent."Entry No.");
                        exit(true);
                    end;

                    trigger OnValidate()
                    begin
                        Setting.Modify();
                        CurrPage.Update(false);
                    end;
                }
            }
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
                field(HostFn; HostNo()) { ApplicationArea = All; }
            }
            part(Other; "NB FS Other Part") { ApplicationArea = All; }
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No."), "Code" = field("Code"), Name = field(Name);
            }
        }
    }

    var
        Setting: Record "NB FS Setting";
        Log: Codeunit "NB FS Log";

    local procedure HostNo(): Integer
    begin
        Log.Add('H.FN' + Format(Rec."Entry No."));
        exit(Rec."Entry No.");
    end;

    trigger OnOpenPage()
    begin
        if not Setting.Get() then
            Setting.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;
}

page 62560 "NB FS List Type Part Host"
{
    PageType = List;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Plain; "NB FS List Type Part") { ApplicationArea = All; }
        }
    }
}

page 62565 "NB FS List Type Part"
{
    PageType = List;
    SourceTable = "NB FS Child";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ChildNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NB FS Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('L.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('L.AGCR' + Format(Rec."Entry No."));
    end;
}

page 62561 "NB FS Provider List"
{
    PageType = List;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(LineDetail; "NB FS Lines")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Entry No." = field("Entry No.");
            }
        }
    }
}

page 62562 "NB FS Code Card"
{
    PageType = Card;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            field(ParentCode; Rec."Code") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }

    var
        Log: Codeunit "NB FS Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;
}

page 62563 "NB FS Ping Info"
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

    procedure Ping()
    begin
        CurrPage.Update(false);
    end;
}

// The host's OnAfterGetCurrRecord updates its hidden part, so that part waits for its refresh after each read of the host.
page 62564 "NB FS Ping Card"
{
    PageType = Card;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            part(Info; "NB FS Info") { ApplicationArea = All; }
            part(Ping; "NB FS Ping Info")
            {
                ApplicationArea = All;
                Visible = ShowPing;
            }
        }
    }

    var
        ShowPing: Boolean;

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Ping.Page.Ping();
    end;
}

// The host's OnAfterGetCurrRecord updates the page once the test armed it.
page 62566 "NB FS Update Card"
{
    PageType = Card;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }

    var
        Log: Codeunit "NB FS Log";

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
        if Log.TakeArmed() then
            CurrPage.Update(false);
    end;
}

// A Card whose OnAfterGetCurrRecord, when armed, refreshes its part only.
page 62568 "NB FS Part Update Card"
{
    PageType = Card;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }

    var
        Log: Codeunit "NB FS Log";

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
        if Log.TakeArmed() then
            CurrPage.Lines.Page.Update(false);
    end;
}

// A ListPart without code, and a List host whose only part it is.
page 62569 "NB FS Plain Lines"
{
    PageType = ListPart;
    SourceTable = "NB FS Child";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ChildNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }
}

page 62570 "NB FS Plain Lines List"
{
    PageType = List;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NB FS Plain Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }
}

// ListParts without code of their own that run code through a page extension and a subscriber, each on a List host of its
// own, and a List host that shows a part without code beside a part with code that a literal Visible = false leaves out.
page 62571 "NB FS Ext Lines"
{
    PageType = ListPart;
    SourceTable = "NB FS Child";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ChildNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }
}

pageextension 62572 "NB FS Ext Lines Ext" extends "NB FS Ext Lines"
{
    var
        Log: Codeunit "NB FS Log";

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('L.EXT' + Format(Rec."Entry No."));
    end;
}

page 62573 "NB FS Sub Lines"
{
    PageType = ListPart;
    SourceTable = "NB FS Child";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ChildNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }
}

codeunit 62574 "NB FS Sub"
{
    var
        Log: Codeunit "NB FS Log";

    [EventSubscriber(ObjectType::Page, Page::"NB FS Sub Lines", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure OnSubLinesAfterGetCurrRecord(var Rec: Record "NB FS Child")
    begin
        Log.Add('L.SUB' + Format(Rec."Entry No."));
    end;
}

page 62575 "NB FS Code Lines List"
{
    PageType = List;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(ExtLines; "NB FS Ext Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }
}

page 62582 "NB FS Sub Lines List"
{
    PageType = List;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(SubLines; "NB FS Sub Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }
}

page 62583 "NB FS Left Out List"
{
    PageType = List;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NB FS Plain Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(LeftOut; "NB FS Lines")
            {
                ApplicationArea = All;
                Visible = false;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }
}

// A Document host.
page 62576 "NB FS Document"
{
    PageType = Document;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }

    var
        Log: Codeunit "NB FS Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;
}

// A Card host whose part runs no code.
page 62578 "NB FS Plain Card"
{
    PageType = Card;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            part(Lines; "NB FS Plain Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }
}

// A Worksheet that denies both Editable and InsertAllowed, over a part that runs code.
page 62579 "NB FS Shut Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB FS Parent";
    Editable = false;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }
}

// A Card host that CurrPage.Editable(false) makes read-only when it opens, over a part that runs code.
page 62580 "NB FS Locked Card"
{
    PageType = Card;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;
}

// A Worksheet that denies Editable only, over a part that runs code.
page 62581 "NB FS ReadOnly Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB FS Parent";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }
}

// A host without a PageType, over a part that runs code (FirstStayParts.al cells 58-63 measure such a host).
page 62577 "NB FS Default Card"
{
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }

    var
        Log: Codeunit "NB FS Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;
}

// A CardPart over the children, linked by a field, that logs its triggers.
page 62584 "NB FS Line Card Part"
{
    PageType = CardPart;
    SourceTable = "NB FS Child";

    layout
    {
        area(Content)
        {
            field(ChildNo; Rec."Entry No.") { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "NB FS Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('L.AGR' + Format(Rec."Entry No."));
    end;
}

// A List host over that CardPart.
page 62585 "NB FS Card Part List"
{
    PageType = List;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NB FS Line Card Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }
}

// A ListPart over the children that runs OnNewRecord.
page 62586 "NB FS New Lines"
{
    PageType = ListPart;
    SourceTable = "NB FS Child";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ChildNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NB FS Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('L.New');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('L.AGR' + Format(Rec."Entry No."));
    end;
}

// A List host over that ListPart, linked by a field.
page 62587 "NB FS New Lines List"
{
    PageType = List;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NB FS New Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }
}

// A List host over a ListPart that runs code and has no link.
page 62588 "NB FS Free Lines List"
{
    PageType = List;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NB FS Lines") { ApplicationArea = All; }
        }
    }
}

// The Card host, which its OnOpenPage puts on its last row.
page 62589 "NB FS Last Card"
{
    PageType = Card;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }

    var
        Log: Codeunit "NB FS Log";

    trigger OnOpenPage()
    begin
        Rec.FindLast();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;
}

// A Card host that finds its own rows, over a linked ListPart that runs code.
page 62590 "NB FS Find Card"
{
    PageType = Card;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
    }

    var
        Log: Codeunit "NB FS Log";

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;
}

// A List host over a linked and an unlinked ListPart that run code.
page 62591 "NB FS Two Lines List"
{
    PageType = List;
    SourceTable = "NB FS Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NB FS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB FS Lines") { ApplicationArea = All; }
        }
    }
}
