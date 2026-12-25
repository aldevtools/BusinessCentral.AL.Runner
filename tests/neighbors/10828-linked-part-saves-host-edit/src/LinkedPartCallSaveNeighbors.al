// Neighbors of al-runner issue 10828 (corpus PRs 2245, 2508 and 2723, pages/parts/LinkedPartCallSavesHostEdit.al): on a
// TestPage that holds an unsaved edit of its stored row, the first call on its one ListPart, linked to the host's key by
// SubPageLink, saves the edit (`linked_part_saves_host_edit.rs`). Served_* are shapes the probes measure; Kept_* change one
// fact the probes hold fixed and keep main's path: the host and part tables must read line for line as the probe's (its
// trigger bodies and field properties included), so a host table with a failing, writing or extra field, or a part table with
// a trigger, keeps main's path. Any number of rows matching the link is served; a table whose rows all miss it and include
// one sorting before the key value keeps main's path, and so does a log or a `Show` that declares other types than the
// probe's. Not reachable, so no test: a Provider on the part (it names a second part, which the gate refuses as two parts) and marks
// on the host's Rec (a TestPage has no call that marks, and a host page with a trigger or run modally keeps main's path).
// Each test fails on purpose with its trace, so the table shows what both binaries did.

table 51700 "NB LPS Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

table 51701 "NB LPS Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }
}

codeunit 51702 "NB LPS Log"
{
    SingleInstance = true;

    var
        Entries: Text;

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
        exit('[' + Result + ']');
    end;
}

table 51720 "NB LPS Fail Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
        Error('NB LPS modify failed');
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

table 51731 "NB LPS Validate Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30])
        {
            DataClassification = SystemMetadata;
            trigger OnValidate()
            var
                Log: Codeunit "NB LPS Log";
            begin
                Log.Add('H.Name.OnValidate');
            end;
        }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

table 51730 "NB LPS Other"
{
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 51732 "NB LPS Validate Card"
{
    PageType = Card;
    SourceTable = "NB LPS Validate Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51703 "NB LPS Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPS Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }
}

page 51711 "NB LPS Line Card"
{
    PageType = CardPart;
    SourceTable = "NB LPS Line";

    layout
    {
        area(Content)
        {
            field("Line No."; Rec."Line No.") { ApplicationArea = All; }
        }
    }
}

page 51713 "NB LPS Lines Trig"
{
    PageType = ListPart;
    SourceTable = "NB LPS Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('L.OnAfterGetCurrRecord');
    end;
}

page 51704 "NB LPS Card"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51705 "NB LPS ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51706 "NB LPS Document"
{
    PageType = Document;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51707 "NB LPS Card NonKeyLink"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field(Name); }
        }
    }
}

page 51708 "NB LPS Card View"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); SubPageView = sorting("Doc No.", "Line No."); }
        }
    }
}

page 51709 "NB LPS Card HostTrigger"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('P.OnModifyRecord');
        exit(true);
    end;
}

page 51710 "NB LPS Card TwoParts"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
            part(Lines2; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51712 "NB LPS Card CardPart"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Line Card") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51714 "NB LPS Card PartTrig"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines Trig") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51717 "NB LPS Card ConstLink"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."), "Line No." = const(0); }
        }
    }
}

page 51721 "NB LPS Fail Card"
{
    PageType = Card;
    SourceTable = "NB LPS Fail Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

table 51733 "NB LPS Code Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

page 51734 "NB LPS Code Card"
{
    PageType = Card;
    SourceTable = "NB LPS Code Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

table 51735 "NB LPS Write Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
        Name := 'W';
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

page 51736 "NB LPS Write Card"
{
    PageType = Card;
    SourceTable = "NB LPS Write Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

table 51737 "NB LPS Modify Other Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
        Other: Record "NB LPS Other";
    begin
        Log.Add('H.OnModify:' + Show());
        Other.Get('O1');
        Other.Modify();
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

page 51738 "NB LPS Modify Other Card"
{
    PageType = Card;
    SourceTable = "NB LPS Modify Other Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

table 51739 "NB LPS NotBlank Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; NotBlank = true; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

page 51743 "NB LPS NotBlank Card"
{
    PageType = Card;
    SourceTable = "NB LPS NotBlank Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

table 51744 "NB LPS InitValue Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; InitValue = 'I'; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

page 51745 "NB LPS InitValue Card"
{
    PageType = Card;
    SourceTable = "NB LPS InitValue Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

table 51746 "NB LPS Trig Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('L.OnInsert');
    end;
}

page 51747 "NB LPS Trig Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPS Trig Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }
}

page 51748 "NB LPS Card TrigLine"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Trig Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51783 "NB LPS Lines ReadOnly"
{
    PageType = ListPart;
    SourceTable = "NB LPS Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }
}

page 51786 "NB LPS Card ReadOnly"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines ReadOnly") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51784 "NB LPS Lines Hidden"
{
    PageType = ListPart;
    SourceTable = "NB LPS Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Visible = false; }
            }
        }
    }
}

page 51787 "NB LPS Card Hidden"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines Hidden") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51785 "NB LPS Lines BlankZero"
{
    PageType = ListPart;
    SourceTable = "NB LPS Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; BlankZero = true; }
            }
        }
    }
}

page 51788 "NB LPS Card BlankZero"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines BlankZero") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51789 "NB LPS Lines DocNo"
{
    PageType = ListPart;
    SourceTable = "NB LPS Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Doc No."; Rec."Doc No.") { ApplicationArea = All; }
            }
        }
    }
}

page 51792 "NB LPS Card DocNo"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines DocNo") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51790 "NB LPS Lines TwoColumns"
{
    PageType = ListPart;
    SourceTable = "NB LPS Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Doc No."; Rec."Doc No.") { ApplicationArea = All; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }
}

page 51793 "NB LPS Card TwoColumns"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines TwoColumns") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51791 "NB LPS Lines NoRepeater"
{
    PageType = ListPart;
    SourceTable = "NB LPS Line";

    layout
    {
        area(Content)
        {
            field("Line No."; Rec."Line No.") { ApplicationArea = All; }
        }
    }
}

page 51794 "NB LPS Card NoRepeater"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines NoRepeater") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51795 "NB LPS Card SystemPart"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
        area(FactBoxes)
        {
            systempart(Links; Links) { ApplicationArea = All; }
        }
    }
}

page 51796 "NB LPS Card PartNested"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
            }
        }
    }
}

page 51797 "NB LPS Card NameOnly"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51798 "NB LPS Card TwoGroups"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            group(More)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51799 "NB LPS Card NoGroup"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51800 "NB LPS Card Grid"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            grid(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51801 "NB LPS Card PartFirst"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

page 51802 "NB LPS Card EmptyActions"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
    actions
    {
        area(Processing)
        {
        }
    }
}

page 51803 "NB LPS Lines PartSys"
{
    PageType = ListPart;
    SourceTable = "NB LPS Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
            systempart(Links; Links) { ApplicationArea = All; }
        }
    }
}

page 51804 "NB LPS Card PartSys"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines PartSys") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 51805 "NB LPS Lines PartBeside"
{
    PageType = ListPart;
    SourceTable = "NB LPS Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
            }
            field("Line No."; Rec."Line No.") { ApplicationArea = All; }
        }
    }
}

page 51806 "NB LPS Card PartBeside"
{
    PageType = Card;
    SourceTable = "NB LPS Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines PartBeside") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

// The shapes main and the head both run; Kept_* keep main's answer.
codeunit 51750 "NB LPS Trace"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        Answers: Dictionary of [Text, Boolean];
        AlsoToTable: Boolean;
        Separator: Text;
        SeparatorBetween: Boolean;
        Custom: Boolean;

    procedure Add(Line: Text)
    var
        Entry: Record "NB LPS Trace Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line));
            Entry.Insert();
        end;
    end;

    procedure Take(): Text
    var
        Line: Text;
        Result: Text;
    begin
        foreach Line in Lines do
            Result += Line + ';';
        if Lines.Count() > 0 then
            Lines.RemoveRange(1, Lines.Count());
        exit('[' + Result + ']');
    end;
}

table 51751 "NB LPS Trace Entry"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Seq; Integer) { AutoIncrement = true; }
        field(2; Line; Text[250]) { }
    }

    keys
    {
        key(PK; Seq) { Clustered = true; }
    }
}

table 51760 "NB LPS Trace Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Trace";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Trace";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

page 51761 "NB LPS Trace Card"
{
    PageType = Card;
    SourceTable = "NB LPS Trace Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

codeunit 51752 "NB LPS Trace Line"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        Answers: Dictionary of [Text, Boolean];
        AlsoToTable: Boolean;
        Separator: Text;
        SeparatorBetween: Boolean;
        Custom: Boolean;

    procedure Add(Line: Text[10])
    var
        Entry: Record "NB LPS Trace Line Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line));
            Entry.Insert();
        end;
    end;

    procedure Take(): Text
    var
        Line: Text;
        Result: Text;
    begin
        foreach Line in Lines do
            Result += Line + ';';
        if Lines.Count() > 0 then
            Lines.RemoveRange(1, Lines.Count());
        exit('[' + Result + ']');
    end;
}

table 51753 "NB LPS Trace Line Entry"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Seq; Integer) { AutoIncrement = true; }
        field(2; Line; Text[250]) { }
    }

    keys
    {
        key(PK; Seq) { Clustered = true; }
    }
}

table 51762 "NB LPS TraceShortLine Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Trace Line";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Trace Line";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

page 51763 "NB LPS TraceShortLine Card"
{
    PageType = Card;
    SourceTable = "NB LPS TraceShortLine Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

codeunit 51754 "NB LPS Trace List"
{
    SingleInstance = true;

    var
        Lines: List of [Text[10]];
        Answers: Dictionary of [Text, Boolean];
        AlsoToTable: Boolean;
        Separator: Text;
        SeparatorBetween: Boolean;
        Custom: Boolean;

    procedure Add(Line: Text)
    var
        Entry: Record "NB LPS Trace List Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line));
            Entry.Insert();
        end;
    end;

    procedure Take(): Text
    var
        Line: Text;
        Result: Text;
    begin
        foreach Line in Lines do
            Result += Line + ';';
        if Lines.Count() > 0 then
            Lines.RemoveRange(1, Lines.Count());
        exit('[' + Result + ']');
    end;
}

table 51755 "NB LPS Trace List Entry"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Seq; Integer) { AutoIncrement = true; }
        field(2; Line; Text[250]) { }
    }

    keys
    {
        key(PK; Seq) { Clustered = true; }
    }
}

table 51764 "NB LPS TraceShortList Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Trace List";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Trace List";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

page 51765 "NB LPS TraceShortList Card"
{
    PageType = Card;
    SourceTable = "NB LPS TraceShortList Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

codeunit 51756 "NB LPS Entries Log"
{
    SingleInstance = true;

    var
        Entries: Text[10];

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
        exit('[' + Result + ']');
    end;
}

table 51766 "NB LPS ShortEntries Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Entries Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Entries Log";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

page 51767 "NB LPS ShortEntries Card"
{
    PageType = Card;
    SourceTable = "NB LPS ShortEntries Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

codeunit 51757 "NB LPS Entry Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text[10])
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Entries := '';
        exit('[' + Result + ']');
    end;
}

table 51768 "NB LPS ShortEntry Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Entry Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Entry Log";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    procedure Show(): Text
    begin
        exit("No." + '/' + Name);
    end;
}

page 51769 "NB LPS ShortEntry Card"
{
    PageType = Card;
    SourceTable = "NB LPS ShortEntry Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

table 51770 "NB LPS ShortShow Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB LPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    procedure Show(): Text[3]
    begin
        exit("No." + '/' + Name);
    end;
}

page 51771 "NB LPS ShortShow Card"
{
    PageType = Card;
    SourceTable = "NB LPS ShortShow Host";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB LPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

codeunit 51740 "NB LPS Tests"
{
    Subtype = Test;


    var
        Log: Codeunit "NB LPS Log";
        Trace: Text;

    local procedure Initialize()
    var
        Host: Record "NB LPS Host";
        FailHost: Record "NB LPS Fail Host";
        Line: Record "NB LPS Line";
        Other: Record "NB LPS Other";
    begin
        Host.DeleteAll();
        FailHost.DeleteAll();
        Line.DeleteAll();
        Other.DeleteAll();
        Log.Take();
    end;

    local procedure AddHost()
    var
        Host: Record "NB LPS Host";
    begin
        Host."No." := 'H1';
        Host.Name := 'Stored';
        Host.Insert();
        Log.Take();
    end;

    local procedure AddLine(DocNo: Code[20]; LineNo: Integer)
    var
        Line: Record "NB LPS Line";
    begin
        Line."Doc No." := DocNo;
        Line."Line No." := LineNo;
        Line.Insert();
    end;

    local procedure Rows(): Text
    var
        Host: Record "NB LPS Host";
        Result: Text;
    begin
        Result := Format(Host.Count());
        if Host.FindSet() then
            repeat
                Result += '|' + Host."No." + '/' + Host.Name;
            until Host.Next() = 0;
        exit(Result);
    end;

    [Test]
    procedure Served_Card_OpenEdit_PartVisible()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_OpenEdit_PartNew()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        P.Lines.New();
        R += ' read ' + '' + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Document_OpenNew_New_PartLast()
    var
        P: TestPage "NB LPS Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Last()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Document_OpenEdit_ColumnValue()
    var
        P: TestPage "NB LPS Document";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + P.Lines."Line No.".Value() + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_OpenEdit_New_PartVisible()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.New();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostReadBefore()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := P.Name.Value();
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_TwoSetValues()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N0');
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_CodeTyped()
    var
        V: Record "NB LPS Code Host";
        P: TestPage "NB LPS Code Card";
        R: Text;
    begin
        Initialize();
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        Log.Take();
        P.OpenEdit();
        P.Code2.SetValue('C1');
        R := 'typed ' + Log.Take();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take();
        P.Close();
        R += ' close ' + Log.Take();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostTriggerWritesField()
    var
        V: Record "NB LPS Write Host";
        P: TestPage "NB LPS Write Card";
        R: Text;
    begin
        Initialize();
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        Log.Take();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take();
        P.Close();
        R += ' close ' + Log.Take();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostTriggerModifiesOther()
    var
        V: Record "NB LPS Modify Other Host";
        P: TestPage "NB LPS Modify Other Card";
        R: Text;
    begin
        Initialize();
        InsertOther();
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        Log.Take();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take();
        P.Close();
        R += ' close ' + Log.Take();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostFieldNotBlank()
    var
        V: Record "NB LPS NotBlank Host";
        P: TestPage "NB LPS NotBlank Card";
        R: Text;
    begin
        Initialize();
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        Log.Take();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take();
        P.Close();
        R += ' close ' + Log.Take();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostFieldInitValue()
    var
        V: Record "NB LPS InitValue Host";
        P: TestPage "NB LPS InitValue Card";
        R: Text;
    begin
        Initialize();
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        Log.Take();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take();
        P.Close();
        R += ' close ' + Log.Take();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_PartTableTrigger()
    var
        V: Record "NB LPS Host";
        P: TestPage "NB LPS Card TrigLine";
        R: Text;
    begin
        Initialize();
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        Log.Take();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take();
        P.Close();
        R += ' close ' + Log.Take();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_OpenEdit_MatchRow_PartVisible()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        AddLine('H1', 30000);
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_OpenEdit_OneOtherRow_PartVisible()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        AddLine('X9', 10000);
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_NonKeyLink()
    var
        P: TestPage "NB LPS Card NonKeyLink";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_ConstLinkEntry()
    var
        P: TestPage "NB LPS Card ConstLink";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_SubPageView()
    var
        P: TestPage "NB LPS Card View";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostTrigger()
    var
        P: TestPage "NB LPS Card HostTrigger";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_PartTrigger()
    var
        P: TestPage "NB LPS Card PartTrig";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_TwoParts()
    var
        P: TestPage "NB LPS Card TwoParts";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_CardPart()
    var
        P: TestPage "NB LPS Card CardPart";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_ColumnVisible()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines."Line No.".Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostFiltered()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Filter.SetFilter("No.", 'H1');
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_WriteBetween()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        InsertOther();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostFieldValidate()
    var
        VHost: Record "NB LPS Validate Host";
        P: TestPage "NB LPS Validate Card";
        R: Text;
    begin
        Initialize();
        VHost.DeleteAll();
        VHost."No." := 'H1';
        VHost.Name := 'Stored';
        VHost.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take();
        P.Close();
        R += ' close ' + Log.Take();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_Trapped()
    var
        Host: Record "NB LPS Host";
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        Host.Get('H1');
        P.Trap();
        Page.Run(Page::"NB LPS Card", Host);
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;


    [Test]
    procedure Served_Card_OpenEdit_OtherRows_PartLast()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        AddLine('X9', 10000);
        AddLine('X9', 20000);
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Last()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_ListPlus_OpenNew_New_OtherRows_PartEditable()
    var
        P: TestPage "NB LPS ListPlus";
        R: Text;
    begin
        Initialize();
        AddLine('X9', 10000);
        AddLine('X9', 20000);
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Editable()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_OpenEdit_MatchRow_PartEditable()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        AddLine('H1', 30000);
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Editable()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_OpenEdit_MatchRow_PartLast()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        AddLine('H1', 30000);
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Last()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_OpenEdit_TwoMatchRows_PartVisible()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        AddLine('H1', 10000);
        AddLine('H1', 20000);
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_OtherRowsBefore()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        AddLine('A', 10000);
        AddLine('A', 20000);
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_OpenEdit_TwoOtherDocs_PartVisible()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        AddLine('X8', 10000);
        AddLine('X9', 20000);
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_OpenEdit_ThreeOtherRows_PartVisible()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        AddLine('X9', 10000);
        AddLine('X9', 20000);
        AddLine('X9', 30000);
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_OpenEdit_OtherAndMatchRow_PartVisible()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        AddLine('A', 10000);
        AddLine('A', 20000);
        AddLine('H1', 30000);
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_Log_Trace()
    var
        V: Record "NB LPS Trace Host";
        Trace: Codeunit "NB LPS Trace";
        P: TestPage "NB LPS Trace Card";
        R: Text;
    begin
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        Trace.Take();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Trace.Take();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Trace.Take();
        P.Close();
        R += ' close ' + Trace.Take();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_Log_TraceShortLine()
    var
        V: Record "NB LPS TraceShortLine Host";
        P: TestPage "NB LPS TraceShortLine Card";
        R: Text;
    begin
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'read ' + Format(P.Lines.Visible());
        asserterror P.Close();
        R += ' close ' + GetLastErrorText();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_Log_TraceShortList()
    var
        V: Record "NB LPS TraceShortList Host";
        P: TestPage "NB LPS TraceShortList Card";
        R: Text;
    begin
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'read ' + Format(P.Lines.Visible());
        asserterror P.Close();
        R += ' close ' + GetLastErrorText();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_Log_ShortEntries()
    var
        V: Record "NB LPS ShortEntries Host";
        P: TestPage "NB LPS ShortEntries Card";
        R: Text;
    begin
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'read ' + Format(P.Lines.Visible());
        asserterror P.Close();
        R += ' close ' + GetLastErrorText();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_Log_ShortEntry()
    var
        V: Record "NB LPS ShortEntry Host";
        P: TestPage "NB LPS ShortEntry Card";
        R: Text;
    begin
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'read ' + Format(P.Lines.Visible());
        asserterror P.Close();
        R += ' close ' + GetLastErrorText();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_Log_ShortShow()
    var
        V: Record "NB LPS ShortShow Host";
        P: TestPage "NB LPS ShortShow Card";
        R: Text;
    begin
        V.DeleteAll();
        V."No." := 'H1';
        V.Name := 'Stored';
        V.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'read ' + Format(P.Lines.Visible());
        asserterror P.Close();
        R += ' close ' + GetLastErrorText();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_OpenEdit_SeventyMatchRows_PartLast()
    var
        P: TestPage "NB LPS Card";
        R: Text;
        i: Integer;
    begin
        Initialize();
        AddHost();
        for i := 1 to 70 do
            AddLine('H1', i);
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Last()) + ' ' + Log.Take() + Rows();
        R += ' shown ' + P.Lines."Line No.".Value() + ' ' + Log.Take();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_OtherRowsBothSides()
    var
        P: TestPage "NB LPS Card";
        R: Text;
        i: Integer;
    begin
        Initialize();
        AddHost();
        AddLine('A', 10000);
        AddLine('X9', 10000);
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_PartColumnReadOnly()
    var
        P: TestPage "NB LPS Card ReadOnly";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_PartColumnHidden()
    var
        P: TestPage "NB LPS Card Hidden";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_PartColumnBlankZero()
    var
        P: TestPage "NB LPS Card BlankZero";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_BlankTyped()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_TwoStoredHosts()
    var
        Host: Record "NB LPS Host";
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        Host."No." := 'H2';
        Host.Name := 'Other';
        Host.Insert();
        Log.Take();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_OpenNew_OtherHostStored()
    var
        Host: Record "NB LPS Host";
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        Host."No." := 'H2';
        Host.Name := 'Other';
        Host.Insert();
        Log.Take();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_OpenEdit_BlankKeyHost()
    var
        Host: Record "NB LPS Host";
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        Host.Name := 'Stored';
        Host.Insert();
        Log.Take();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_PartDocNo()
    var
        P: TestPage "NB LPS Card DocNo";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_PartTwoColumns()
    var
        P: TestPage "NB LPS Card TwoColumns";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_PartNoRepeater()
    var
        P: TestPage "NB LPS Card NoRepeater";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    [HandlerFunctions('ModalCall')]
    procedure Kept_Card_ModalHost()
    var
        Host: Record "NB LPS Host";
        CardPage: Page "NB LPS Card";
    begin
        Initialize();
        AddHost();
        Commit();
        Trace := '';
        Host.Get('H1');
        CardPage.SetRecord(Host);
        CardPage.RunModal();
        Error('trace: %1', Trace + ' close ' + Log.Take() + Rows());
    end;

    [Test]
    [HandlerFunctions('ModalCall')]
    procedure Kept_Card_LookupHost()
    var
        Host: Record "NB LPS Host";
        CardPage: Page "NB LPS Card";
    begin
        Initialize();
        AddHost();
        Commit();
        Trace := '';
        Host.Get('H1');
        CardPage.LookupMode(true);
        CardPage.SetRecord(Host);
        CardPage.RunModal();
        Error('trace: %1', Trace + ' close ' + Log.Take() + Rows());
    end;

    [ModalPageHandler]
    procedure ModalCall(var P: TestPage "NB LPS Card")
    begin
        P.Name.SetValue('N1');
        Trace := 'typed ' + Log.Take() + Rows();
        Trace += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
    end;

    [Test]
    procedure Kept_Card_HostSystemPart()
    var
        P: TestPage "NB LPS Card SystemPart";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostPartNested()
    var
        P: TestPage "NB LPS Card PartNested";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostNameOnly()
    var
        P: TestPage "NB LPS Card NameOnly";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostTwoGroups()
    var
        P: TestPage "NB LPS Card TwoGroups";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostNoGroup()
    var
        P: TestPage "NB LPS Card NoGroup";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostGrid()
    var
        P: TestPage "NB LPS Card Grid";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostPartFirst()
    var
        P: TestPage "NB LPS Card PartFirst";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_HostEmptyActions()
    var
        P: TestPage "NB LPS Card EmptyActions";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_PartSys()
    var
        P: TestPage "NB LPS Card PartSys";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_PartBeside()
    var
        P: TestPage "NB LPS Card PartBeside";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;

    local procedure InsertOther()
    var
        Other: Record "NB LPS Other";
    begin
        Other."No." := 'O1';
        Other.Insert();
    end;
}

// A shape the probe measures that main refuses (a first field read on a ListPlus): apart, so that refusal on main does
// not reach the tests above.
codeunit 51741 "NB LPS Main Refused Tests"
{
    Subtype = Test;


    var
        Log: Codeunit "NB LPS Log";

    local procedure Initialize()
    var
        Host: Record "NB LPS Host";
        FailHost: Record "NB LPS Fail Host";
        Line: Record "NB LPS Line";
        Other: Record "NB LPS Other";
    begin
        Host.DeleteAll();
        FailHost.DeleteAll();
        Line.DeleteAll();
        Other.DeleteAll();
        Log.Take();
    end;

    local procedure AddHost()
    var
        Host: Record "NB LPS Host";
    begin
        Host."No." := 'H1';
        Host.Name := 'Stored';
        Host.Insert();
        Log.Take();
    end;

    local procedure AddLine(DocNo: Code[20])
    var
        Line: Record "NB LPS Line";
    begin
        Line."Doc No." := DocNo;
        Line."Line No." := 10000;
        Line.Insert();
    end;

    local procedure Rows(): Text
    var
        Host: Record "NB LPS Host";
        Result: Text;
    begin
        Result := Format(Host.Count());
        if Host.FindSet() then
            repeat
                Result += '|' + Host."No." + '/' + Host.Name;
            until Host.Next() = 0;
        exit(Result);
    end;

    [Test]
    procedure Served_ListPlus_OpenNew_ColumnValue()
    var
        P: TestPage "NB LPS ListPlus";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + P.Lines."Line No.".Value() + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;
}

// A failing OnModify, which no cell measures: the host table is not the probe's, so main's path, the error at Close. Apart
// from the tests above, as its error ends the transaction.
codeunit 51742 "NB LPS Fail Tests"
{
    Subtype = Test;


    var
        Log: Codeunit "NB LPS Log";

    local procedure Initialize()
    var
        Host: Record "NB LPS Host";
        FailHost: Record "NB LPS Fail Host";
        Line: Record "NB LPS Line";
        Other: Record "NB LPS Other";
    begin
        Host.DeleteAll();
        FailHost.DeleteAll();
        Line.DeleteAll();
        Other.DeleteAll();
        Log.Take();
    end;

    local procedure AddHost()
    var
        Host: Record "NB LPS Host";
    begin
        Host."No." := 'H1';
        Host.Name := 'Stored';
        Host.Insert();
        Log.Take();
    end;

    local procedure AddLine(DocNo: Code[20])
    var
        Line: Record "NB LPS Line";
    begin
        Line."Doc No." := DocNo;
        Line."Line No." := 10000;
        Line.Insert();
    end;

    local procedure Rows(): Text
    var
        Host: Record "NB LPS Host";
        Result: Text;
    begin
        Result := Format(Host.Count());
        if Host.FindSet() then
            repeat
                Result += '|' + Host."No." + '/' + Host.Name;
            until Host.Next() = 0;
        exit(Result);
    end;

    [Test]
    procedure Kept_Card_FailingSave()
    var
        FailHost: Record "NB LPS Fail Host";
        P: TestPage "NB LPS Fail Card";
        R: Text;
    begin
        Initialize();
        FailHost."No." := 'H1';
        FailHost.Name := 'Stored';
        FailHost.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'read ' + Format(P.Lines.Visible());
        asserterror P.Close();
        R += ' close ' + GetLastErrorText();
        Error('trace: %1', R);
    end;
}

// Each test a binary refuses is in a codeunit of its own: a refusal flags every later test of its codeunit.
codeunit 51780 "NB LPS Row 1 Tests"
{
    Subtype = Test;


    var
        Log: Codeunit "NB LPS Log";

    local procedure Initialize()
    var
        Host: Record "NB LPS Host";
        FailHost: Record "NB LPS Fail Host";
        Line: Record "NB LPS Line";
        Other: Record "NB LPS Other";
    begin
        Host.DeleteAll();
        FailHost.DeleteAll();
        Line.DeleteAll();
        Other.DeleteAll();
        Log.Take();
    end;

    local procedure AddHost()
    var
        Host: Record "NB LPS Host";
    begin
        Host."No." := 'H1';
        Host.Name := 'Stored';
        Host.Insert();
        Log.Take();
    end;

    local procedure AddLine(DocNo: Code[20]; LineNo: Integer)
    var
        Line: Record "NB LPS Line";
    begin
        Line."Doc No." := DocNo;
        Line."Line No." := LineNo;
        Line.Insert();
    end;

    local procedure Rows(): Text
    var
        Host: Record "NB LPS Host";
        Result: Text;
    begin
        Result := Format(Host.Count());
        if Host.FindSet() then
            repeat
                Result += '|' + Host."No." + '/' + Host.Name;
            until Host.Next() = 0;
        exit(Result);
    end;

    [Test]
    procedure Served_Card_OpenEdit_MatchRow_ColumnValue()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        AddLine('H1', 30000);
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + P.Lines."Line No.".Value() + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;
}

codeunit 51781 "NB LPS Row 2 Tests"
{
    Subtype = Test;


    var
        Log: Codeunit "NB LPS Log";

    local procedure Initialize()
    var
        Host: Record "NB LPS Host";
        FailHost: Record "NB LPS Fail Host";
        Line: Record "NB LPS Line";
        Other: Record "NB LPS Other";
    begin
        Host.DeleteAll();
        FailHost.DeleteAll();
        Line.DeleteAll();
        Other.DeleteAll();
        Log.Take();
    end;

    local procedure AddHost()
    var
        Host: Record "NB LPS Host";
    begin
        Host."No." := 'H1';
        Host.Name := 'Stored';
        Host.Insert();
        Log.Take();
    end;

    local procedure AddLine(DocNo: Code[20]; LineNo: Integer)
    var
        Line: Record "NB LPS Line";
    begin
        Line."Doc No." := DocNo;
        Line."Line No." := LineNo;
        Line.Insert();
    end;

    local procedure Rows(): Text
    var
        Host: Record "NB LPS Host";
        Result: Text;
    begin
        Result := Format(Host.Count());
        if Host.FindSet() then
            repeat
                Result += '|' + Host."No." + '/' + Host.Name;
            until Host.Next() = 0;
        exit(Result);
    end;

    [Test]
    procedure Served_Card_OpenEdit_OtherAndMatchRow_ColumnValue()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        AddLine('A', 10000);
        AddLine('A', 20000);
        AddLine('H1', 30000);
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + P.Lines."Line No.".Value() + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;
}

codeunit 51782 "NB LPS Row 3 Tests"
{
    Subtype = Test;


    var
        Log: Codeunit "NB LPS Log";

    local procedure Initialize()
    var
        Host: Record "NB LPS Host";
        FailHost: Record "NB LPS Fail Host";
        Line: Record "NB LPS Line";
        Other: Record "NB LPS Other";
    begin
        Host.DeleteAll();
        FailHost.DeleteAll();
        Line.DeleteAll();
        Other.DeleteAll();
        Log.Take();
    end;

    local procedure AddHost()
    var
        Host: Record "NB LPS Host";
    begin
        Host."No." := 'H1';
        Host.Name := 'Stored';
        Host.Insert();
        Log.Take();
    end;

    local procedure AddLine(DocNo: Code[20]; LineNo: Integer)
    var
        Line: Record "NB LPS Line";
    begin
        Line."Doc No." := DocNo;
        Line."Line No." := LineNo;
        Line.Insert();
    end;

    local procedure Rows(): Text
    var
        Host: Record "NB LPS Host";
        Result: Text;
    begin
        Result := Format(Host.Count());
        if Host.FindSet() then
            repeat
                Result += '|' + Host."No." + '/' + Host.Name;
            until Host.Next() = 0;
        exit(Result);
    end;

    [Test]
    procedure Served_Card_OpenEdit_OtherAfterAndMatchRow_ColumnValue()
    var
        P: TestPage "NB LPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        AddLine('X9', 10000);
        AddLine('X9', 20000);
        AddLine('H1', 30000);
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + P.Lines."Line No.".Value() + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;
}

codeunit 51783 "NB LPS Row 4 Tests"
{
    Subtype = Test;


    var
        Log: Codeunit "NB LPS Log";

    local procedure Initialize()
    var
        Host: Record "NB LPS Host";
        FailHost: Record "NB LPS Fail Host";
        Line: Record "NB LPS Line";
        Other: Record "NB LPS Other";
    begin
        Host.DeleteAll();
        FailHost.DeleteAll();
        Line.DeleteAll();
        Other.DeleteAll();
        Log.Take();
    end;

    local procedure AddHost()
    var
        Host: Record "NB LPS Host";
    begin
        Host."No." := 'H1';
        Host.Name := 'Stored';
        Host.Insert();
        Log.Take();
    end;

    local procedure AddLine(DocNo: Code[20]; LineNo: Integer)
    var
        Line: Record "NB LPS Line";
    begin
        Line."Doc No." := DocNo;
        Line."Line No." := LineNo;
        Line.Insert();
    end;

    local procedure Rows(): Text
    var
        Host: Record "NB LPS Host";
        Result: Text;
    begin
        Result := Format(Host.Count());
        if Host.FindSet() then
            repeat
                Result += '|' + Host."No." + '/' + Host.Name;
            until Host.Next() = 0;
        exit(Result);
    end;

    [Test]
    procedure Kept_Card_PartDocNo_ColumnValue()
    var
        P: TestPage "NB LPS Card DocNo";
        R: Text;
    begin
        Initialize();
        AddHost();
        AddLine('H1', 30000);
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows();
        R += ' read ' + P.Lines."Doc No.".Value() + ' ' + Log.Take() + Rows();
        P.Close();
        R += ' close ' + Log.Take() + Rows();
        Error('trace: %1', R);
    end;
}
