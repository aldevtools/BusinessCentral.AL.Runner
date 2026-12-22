// Neighbors of al-runner issue 10725 (corpus PR 2213, pages/parts/NewHostTypedPartCallShapes.al): on a TestPage that holds
// an unsaved edit of its stored row, the first call on a part without a link saves the edit, and a failing save there is
// swallowed. The objects read as the probe's (al-vm pages/part_call_save_pins.rs), renamed. Served_* are members of that
// class the probe measures; Kept_* change one fact outside that class (a Worksheet host) or one whose answer is main's
// (Kept_Card_FactBox) and keep main's path; Swallowed_* are the failing save; Refused_* a page, table or trigger body, a
// step, an error code or a call after the swallow that no cell measures; they come last, since a refused test marks
// every later test of the codeunit ran-after-refused-step. Each test fails on purpose with its trace, so the table shows what both
// binaries did.

table 51500 "NB UPS Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnRename:' + xRec."No." + '>' + "No.");
    end;

    local procedure Show(): Text
    begin
        exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty));
    end;
}

table 51501 "NB UPS Fail Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
        Error('LT NTC OnModify failed');
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnRename:' + xRec."No." + '>' + "No.");
    end;

    local procedure Show(): Text
    begin
        exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty));
    end;
}

table 51502 "NB UPS TestField Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
        TestField(Code2);
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnRename:' + xRec."No." + '>' + "No.");
    end;

    local procedure Show(): Text
    begin
        exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty));
    end;
}

table 51503 "NB UPS Writing Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
        Mark: Record "NB UPS Mark";
    begin
        Log.Add('H.OnModify:' + Show());
        Mark.Id := 1;
        Mark.Insert();
        Error('LT NTC OnModify failed');
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnRename:' + xRec."No." + '>' + "No.");
    end;

    local procedure Show(): Text
    begin
        exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty));
    end;
}

table 51504 "NB UPS Changing Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
        Code2 := 'M';
        Error('LT NTC OnModify failed');
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnRename:' + xRec."No." + '>' + "No.");
    end;

    local procedure Show(): Text
    begin
        exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty));
    end;
}

table 51505 "NB UPS Divide Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
        Zero: Integer;
    begin
        Log.Add('H.OnModify:' + Show());
        Qty := 1 div Zero;
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnRename:' + xRec."No." + '>' + "No.");
    end;

    local procedure Show(): Text
    begin
        exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty));
    end;
}

table 51506 "NB UPS Validated Fail Host"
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
                Log: Codeunit "NB UPS Log";
            begin
                Log.Add('H.Name.OnValidate:' + Name);
            end;
        }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
        Error('LT NTC OnModify failed');
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnRename:' + xRec."No." + '>' + "No.");
    end;

    local procedure Show(): Text
    begin
        exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty));
    end;
}

table 51512 "NB UPS FieldError Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
        FieldError(Code2);
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnRename:' + xRec."No." + '>' + "No.");
    end;

    local procedure Show(): Text
    begin
        exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty));
    end;
}

table 51513 "NB UPS NotFound Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
        Mark: Record "NB UPS Mark";
    begin
        Log.Add('H.OnModify:' + Show());
        Mark.Get(99);
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnRename:' + xRec."No." + '>' + "No.");
    end;

    local procedure Show(): Text
    begin
        exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty));
    end;
}

table 51514 "NB UPS ErrorInfo Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
        Error(ErrorInfo.Create('LT NTC OnModify failed'));
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnRename:' + xRec."No." + '>' + "No.");
    end;

    local procedure Show(): Text
    begin
        exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty));
    end;
}

table 51516 "NB UPS Overflow Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
        Code2 := PadStr('', 21, 'X');
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnRename:' + xRec."No." + '>' + "No.");
    end;

    local procedure Show(): Text
    begin
        exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty));
    end;
}

table 51515 "NB UPS Exists Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
        Mark: Record "NB UPS Mark";
    begin
        Log.Add('H.OnModify:' + Show());
        Mark.Id := 1;
        Mark.Insert();
        Mark.Insert();
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnRename:' + xRec."No." + '>' + "No.");
    end;

    local procedure Show(): Text
    begin
        exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty));
    end;
}

table 51517 "NB UPS Assigning Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
        Code2 := 'M';
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnRename:' + xRec."No." + '>' + "No.");
    end;

    local procedure Show(): Text
    begin
        exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty));
    end;
}

table 51518 "NB UPS Setting Validate Host"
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
                Log: Codeunit "NB UPS Log";
            begin
                Code2 := 'V';
            end;
        }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnInsert:' + Show());
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnModify:' + Show());
        Error('LT NTC OnModify failed');
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('H.OnRename:' + xRec."No." + '>' + "No.");
    end;

    local procedure Show(): Text
    begin
        exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty));
    end;
}

table 51507 "NB UPS Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(2; Note; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

table 51508 "NB UPS Mark"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 51509 "NB UPS Log"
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

page 51510 "NB UPS Lines"
{
    PageType = ListPart;
    SourceTable = "NB UPS Line";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 51511 "NB UPS Traced Lines"
{
    PageType = ListPart;
    SourceTable = "NB UPS Line";
    UsageCategory = None;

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

    trigger OnOpenPage()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('L.OnOpenPage');
    end;
}

page 51541 "NB UPS Line Card Part"
{
    PageType = CardPart;
    SourceTable = "NB UPS Line";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("Line No."; Rec."Line No.") { ApplicationArea = All; }
        }
    }
}

page 51520 "NB UPS Card"
{
    PageType = Card;
    SourceTable = "NB UPS Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51521 "NB UPS ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB UPS Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51522 "NB UPS Document"
{
    PageType = Document;
    SourceTable = "NB UPS Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51523 "NB UPS Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB UPS Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51524 "NB UPS FactBox"
{
    PageType = Card;
    SourceTable = "NB UPS Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51525 "NB UPS TwoParts"
{
    PageType = Card;
    SourceTable = "NB UPS Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
            part(Others; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51526 "NB UPS PartTrigger"
{
    PageType = Card;
    SourceTable = "NB UPS Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Traced Lines") { ApplicationArea = All; }
        }
    }
}

page 51527 "NB UPS HostTrigger"
{
    PageType = Card;
    SourceTable = "NB UPS Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('P.OnAfterGetCurrRecord');
    end;
}

page 51528 "NB UPS Fail"
{
    PageType = Card;
    SourceTable = "NB UPS Fail Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51529 "NB UPS TestField"
{
    PageType = Card;
    SourceTable = "NB UPS TestField Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51530 "NB UPS Writing"
{
    PageType = Card;
    SourceTable = "NB UPS Writing Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51531 "NB UPS Changing"
{
    PageType = Card;
    SourceTable = "NB UPS Changing Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51532 "NB UPS Divide"
{
    PageType = Card;
    SourceTable = "NB UPS Divide Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51533 "NB UPS ValidatedFail"
{
    PageType = Card;
    SourceTable = "NB UPS Validated Fail Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51534 "NB UPS FailListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB UPS Fail Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51535 "NB UPS FailDocument"
{
    PageType = Document;
    SourceTable = "NB UPS Fail Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51536 "NB UPS FieldError"
{
    PageType = Card;
    SourceTable = "NB UPS FieldError Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51537 "NB UPS NotFound"
{
    PageType = Card;
    SourceTable = "NB UPS NotFound Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51538 "NB UPS ErrorInfo"
{
    PageType = Card;
    SourceTable = "NB UPS ErrorInfo Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51540 "NB UPS Overflow"
{
    PageType = Card;
    SourceTable = "NB UPS Overflow Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51542 "NB UPS FailModifyRecord"
{
    PageType = Card;
    SourceTable = "NB UPS Fail Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('P.OnModifyRecord:' + Rec.Name);
        exit(true);
    end;
}

page 51543 "NB UPS FailCardPart"
{
    PageType = Card;
    SourceTable = "NB UPS Fail Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Line Card Part") { ApplicationArea = All; }
        }
    }
}

page 51544 "NB UPS FailView"
{
    PageType = Card;
    SourceTable = "NB UPS Fail Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; SubPageView = where("Line No." = filter(<> 0)); }
        }
    }
}

page 51539 "NB UPS Exists"
{
    PageType = Card;
    SourceTable = "NB UPS Exists Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51545 "NB UPS Assigning"
{
    PageType = Card;
    SourceTable = "NB UPS Assigning Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

page 51546 "NB UPS ModifyRecordAssigns"
{
    PageType = Card;
    SourceTable = "NB UPS Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NB UPS Log";
    begin
        Log.Add('P.OnModifyRecord:' + Rec.Name);
        Rec.Code2 := 'P';
        exit(true);
    end;
}

page 51547 "NB UPS SettingValidate"
{
    PageType = Card;
    SourceTable = "NB UPS Setting Validate Host";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "NB UPS Lines") { ApplicationArea = All; }
        }
    }
}

codeunit 51550 "NB UPS Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB UPS Log";

    local procedure Initialize()
    var
        Ref: RecordRef;
        Line: Record "NB UPS Line";
        Mark: Record "NB UPS Mark";
        TableNo: Integer;
    begin
        foreach TableNo in TableNos() do begin
            Ref.Open(TableNo);
            Ref.DeleteAll();
            Ref.Close();
        end;
        Line.DeleteAll();
        Mark.DeleteAll();
        Log.Take();
    end;

    local procedure TableNos() Result: List of [Integer]
    begin
        Result.Add(51500);
        Result.Add(51501);
        Result.Add(51502);
        Result.Add(51503);
        Result.Add(51504);
        Result.Add(51505);
        Result.Add(51506);
        Result.Add(51512);
        Result.Add(51513);
        Result.Add(51514);
        Result.Add(51516);
        Result.Add(51515);
        Result.Add(51517);
        Result.Add(51518);
    end;

    local procedure AddHost()
    var
        Host: Record "NB UPS Host";
    begin
        Host."No." := 'H1';
        Host.Name := 'Stored';
        Host.Insert();
        Log.Take();
    end;

    local procedure AddRow(TableNo: Integer)
    var
        Ref: RecordRef;
    begin
        Ref.Open(TableNo);
        Ref.Field(1).Value := 'H1';
        Ref.Insert();
        Ref.Close();
        Log.Take();
    end;

    local procedure AddLine()
    var
        Line: Record "NB UPS Line";
    begin
        Line."Line No." := 1;
        Line.Insert();
    end;

    local procedure AddMark(Id: Integer)
    var
        Mark: Record "NB UPS Mark";
    begin
        Mark.Id := Id;
        Mark.Insert();
    end;

    local procedure Marks(): Text
    var
        Mark: Record "NB UPS Mark";
    begin
        exit(Format(Mark.Count()));
    end;

    local procedure Rows(TableNo: Integer): Text
    var
        Ref: RecordRef;
        Result: Text;
    begin
        Ref.Open(TableNo);
        Result := Format(Ref.Count());
        if Ref.FindSet() then
            repeat
                Result += '|' + Format(Ref.Field(1).Value) + '/' + Format(Ref.Field(2).Value) + '/' + Format(Ref.Field(3).Value);
            until Ref.Next() = 0;
        Ref.Close();
        exit(Result);
    end;

    local procedure NewLine(var P: TestPage "NB UPS Card"): Text
    begin
        P.Lines.New();
        exit('new');
    end;

    [Test]
    procedure Served_Card_PartLast()
    var
        P: TestPage "NB UPS Card";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Last()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_PartNew()
    var
        P: TestPage "NB UPS Card";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + NewLine(P) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Document_ColumnEditable()
    var
        P: TestPage "NB UPS Document";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Note.Editable()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_OpenEditStored_PartEditable()
    var
        P: TestPage "NB UPS Card";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Editable()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_Card_CodeTyped()
    var
        P: TestPage "NB UPS Card";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Code2.SetValue('C1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_FactBox()
    var
        P: TestPage "NB UPS FactBox";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Worksheet_PartVisible()
    var
        P: TestPage "NB UPS Worksheet";
        R: Text;
    begin
        Initialize();
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Kept_Card_PartNext()
    var
        P: TestPage "NB UPS Card";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Next()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_LastError()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        R += ' last ' + GetLastErrorText() + '/' + GetLastErrorCode();
        R += ' shown ' + P."No.".Value() + '/' + P.Name.Value() + '/' + P.Code2.Value();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_ThenTypedAgain()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        P.Name.SetValue('N2');
        R += ' typed2 ' + Log.Take();
        R += ' shown ' + P."No.".Value() + '/' + P.Name.Value() + '/' + P.Code2.Value();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_TestFieldOpen()
    var
        P: TestPage "NB UPS TestField";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS TestField Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS TestField Host");
        R += ' last ' + GetLastErrorText() + '/' + GetLastErrorCode();
        R += ' shown ' + P."No.".Value() + '/' + P.Name.Value() + '/' + P.Code2.Value();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_WritingKeepsRow()
    var
        P: TestPage "NB UPS Writing";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Writing Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Writing Host");
        R += ' marks ' + Marks();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Writing Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_ChangingShown()
    var
        P: TestPage "NB UPS Changing";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Changing Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Changing Host");
        R += ' shown ' + P."No.".Value() + '/' + P.Name.Value() + '/' + P.Code2.Value();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Changing Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Served_ListPlus_ColumnValue()
    var
        P: TestPage "NB UPS ListPlus";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + '<' + P.Lines.Note.Value() + '>' + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_ListPlus_LastError()
    var
        P: TestPage "NB UPS FailListPlus";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        R += ' last ' + GetLastErrorText() + '/' + GetLastErrorCode();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Document_ThenEditable()
    var
        P: TestPage "NB UPS FailDocument";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        R += ' again ' + Format(P.Lines.Editable()) + Log.Take();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_DivZero()
    var
        P: TestPage "NB UPS Divide";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Divide Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Divide Host");
        R += ' last ' + GetLastErrorText() + '/' + GetLastErrorCode();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_FieldError()
    var
        P: TestPage "NB UPS FieldError";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS FieldError Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS FieldError Host");
        R += ' last ' + GetLastErrorText() + '/' + GetLastErrorCode();
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_NotFound()
    var
        P: TestPage "NB UPS NotFound";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS NotFound Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS NotFound Host");
        R += ' last ' + GetLastErrorText() + '/' + GetLastErrorCode();
        R += ' shown ' + P."No.".Value() + '/' + P.Name.Value() + '/' + P.Code2.Value();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS NotFound Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_ErrorInfo()
    var
        P: TestPage "NB UPS ErrorInfo";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS ErrorInfo Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS ErrorInfo Host");
        R += ' last ' + GetLastErrorText() + '/' + GetLastErrorCode();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS ErrorInfo Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_ThenNext()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        R += ' next ' + Format(P.Next()) + Log.Take();
        R += ' shown ' + P."No.".Value() + '/' + P.Name.Value() + '/' + P.Code2.Value();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_ThenPrevious()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        R += ' previous ' + Format(P.Previous()) + Log.Take();
        R += ' shown ' + P."No.".Value() + '/' + P.Name.Value() + '/' + P.Code2.Value();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_ThenFirst()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        R += ' first ' + Format(P.First()) + Log.Take();
        R += ' shown ' + P."No.".Value() + '/' + P.Name.Value() + '/' + P.Code2.Value();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_ThenLast()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        R += ' last ' + Format(P.Last()) + Log.Take();
        R += ' shown ' + P."No.".Value() + '/' + P.Name.Value() + '/' + P.Code2.Value();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_ThenNew()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        P.New();
        R += ' new ' + Log.Take();
        R += ' shown ' + P."No.".Value() + '/' + P.Name.Value() + '/' + P.Code2.Value();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_ThenTypedValidated()
    var
        P: TestPage "NB UPS ValidatedFail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Validated Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Validated Fail Host");
        asserterror P.Name.SetValue('N2');
        R += ' validated ' + GetLastErrorText() + '/' + GetLastErrorCode() + Log.Take();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Validated Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Refused_Card_DivZeroThenNext()
    var
        P: TestPage "NB UPS Divide";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Divide Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Divide Host");
        R += ' next ' + Format(P.Next());
        Error('trace: %1', R);
    end;

    [Test]
    procedure Refused_Card_ErrorInfoThenNext()
    var
        P: TestPage "NB UPS ErrorInfo";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS ErrorInfo Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS ErrorInfo Host");
        R += ' next ' + Format(P.Next());
        Error('trace: %1', R);
    end;

    [Test]
    procedure Refused_Card_WritingThenNext()
    var
        P: TestPage "NB UPS Writing";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Writing Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Writing Host");
        R += ' next ' + Format(P.Next());
        Error('trace: %1', R);
    end;

    [Test]
    procedure Refused_Card_ChangingThenNext()
    var
        P: TestPage "NB UPS Changing";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Changing Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Changing Host");
        R += ' next ' + Format(P.Next());
        Error('trace: %1', R);
    end;

    [Test]
    procedure Refused_Card_TestFieldClose()
    var
        P: TestPage "NB UPS TestField";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS TestField Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS TestField Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS TestField Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Refused_Card_TestFieldThenPartVisible()
    var
        P: TestPage "NB UPS TestField";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS TestField Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS TestField Host");
        R += ' again ' + Format(P.Lines.Visible());
        Error('trace: %1', R);
    end;

    [Test]
    procedure Refused_Card_ThenCodeTyped()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        P.Code2.SetValue('C1');
        Error('trace: %1', R);
    end;

    [Test]
    procedure Refused_Card_ThenQtyTyped()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        P.Qty.SetValue('7');
        Error('trace: %1', R);
    end;

    [Test]
    procedure Refused_Card_ThenKeyTyped()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        P."No.".SetValue('K1');
        Error('trace: %1', R);
    end;

    [Test]
    procedure Swallowed_Card_ThenNextThenFirst()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        R += ' next ' + Format(P.Next());
        R += ' first ' + Format(P.First());
        Error('trace: %1', R);
    end;

    [Test]
    procedure Refused_Card_TypedAgainThenNext()
    var
        H: Record "NB UPS Fail Host";
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        P.Name.SetValue('N2');
        R += ' next ' + Format(P.Next());
        Error('trace: %1', R);
    end;

    [Test]
    procedure Refused_Card_InsertThenNext()
    var
        H: Record "NB UPS Fail Host";
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        H."No." := 'Z1';
        H.Insert();
        R += ' next ' + Format(P.Next());
        Error('trace: %1', R);
    end;
}

// The shapes that keep main's path: a codeunit of their own, so none runs after a test main refuses.
codeunit 51551 "NB UPS Main Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB UPS Log";

    local procedure Initialize()
    var
        Ref: RecordRef;
        Line: Record "NB UPS Line";
        Mark: Record "NB UPS Mark";
        TableNo: Integer;
    begin
        foreach TableNo in TableNos() do begin
            Ref.Open(TableNo);
            Ref.DeleteAll();
            Ref.Close();
        end;
        Line.DeleteAll();
        Mark.DeleteAll();
        Log.Take();
    end;

    local procedure TableNos() Result: List of [Integer]
    begin
        Result.Add(51500);
        Result.Add(51501);
        Result.Add(51502);
        Result.Add(51503);
        Result.Add(51504);
        Result.Add(51505);
        Result.Add(51506);
        Result.Add(51512);
        Result.Add(51513);
        Result.Add(51514);
        Result.Add(51516);
        Result.Add(51515);
        Result.Add(51517);
        Result.Add(51518);
    end;

    local procedure AddHost()
    var
        Host: Record "NB UPS Host";
    begin
        Host."No." := 'H1';
        Host.Name := 'Stored';
        Host.Insert();
        Log.Take();
    end;

    local procedure AddRow(TableNo: Integer)
    var
        Ref: RecordRef;
    begin
        Ref.Open(TableNo);
        Ref.Field(1).Value := 'H1';
        Ref.Insert();
        Ref.Close();
        Log.Take();
    end;

    local procedure AddLine()
    var
        Line: Record "NB UPS Line";
    begin
        Line."Line No." := 1;
        Line.Insert();
    end;

    local procedure AddMark(Id: Integer)
    var
        Mark: Record "NB UPS Mark";
    begin
        Mark.Id := Id;
        Mark.Insert();
    end;

    local procedure Marks(): Text
    var
        Mark: Record "NB UPS Mark";
    begin
        exit(Format(Mark.Count()));
    end;

    local procedure Rows(TableNo: Integer): Text
    var
        Ref: RecordRef;
        Result: Text;
    begin
        Ref.Open(TableNo);
        Result := Format(Ref.Count());
        if Ref.FindSet() then
            repeat
                Result += '|' + Format(Ref.Field(1).Value) + '/' + Format(Ref.Field(2).Value) + '/' + Format(Ref.Field(3).Value);
            until Ref.Next() = 0;
        Ref.Close();
        exit(Result);
    end;

    local procedure NewLine(var P: TestPage "NB UPS Card"): Text
    begin
        P.Lines.New();
        exit('new');
    end;

    [Test]
    procedure Main_Card_TwoParts()
    var
        P: TestPage "NB UPS TwoParts";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_PartTrigger()
    var
        P: TestPage "NB UPS PartTrigger";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_HostTrigger()
    var
        P: TestPage "NB UPS HostTrigger";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_OtherErrorCode()
    var
        P: TestPage "NB UPS Overflow";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Overflow Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Overflow Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_OpenEditStoredFail()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        AddRow(Database::"NB UPS Fail Host");
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_PartLastFail()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Last()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_FailModifyRecord()
    var
        P: TestPage "NB UPS FailModifyRecord";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_FailCardPart()
    var
        P: TestPage "NB UPS FailCardPart";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_PartRowFail()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        AddLine();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_FailSubPageView()
    var
        P: TestPage "NB UPS FailView";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_CodeTypedFail()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Code2.SetValue('C1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_Exists()
    var
        P: TestPage "NB UPS Exists";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Exists Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Exists Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_KeyThenNameFail()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P."No.".SetValue('K1');
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_SecondHostRowFail()
    var
        H: Record "NB UPS Fail Host";
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        H."No." := 'H1';
        H.Insert();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        R += ' next ' + Format(P.Next());
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_HostReadFail()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        if P."No.".Value() = 'X' then;
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_WriteBetweenFail()
    var
        P: TestPage "NB UPS Fail";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        AddMark(5);
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Fail Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_ModifyAssigns()
    var
        P: TestPage "NB UPS Assigning";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Assigning Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Assigning Host");
        R += ' shown ' + P."No.".Value() + '/' + P.Name.Value() + '/' + P.Code2.Value();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Assigning Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_ModifyRecordAssigns()
    var
        P: TestPage "NB UPS ModifyRecordAssigns";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Host");
        R += ' shown ' + P."No.".Value() + '/' + P.Name.Value() + '/' + P.Code2.Value();
        P.Close();
        R += ' close ' + Log.Take() + Rows(Database::"NB UPS Host");
        Error('trace: %1', R);
    end;

    [Test]
    procedure Main_Card_FailValidateSets()
    var
        P: TestPage "NB UPS SettingValidate";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        P.Name.SetValue('N1');
        R := 'typed ' + Log.Take() + Rows(Database::"NB UPS Setting Validate Host");
        ClearLastError();
        R += ' read ' + Format(P.Lines.Visible()) + ' ' + Log.Take() + Rows(Database::"NB UPS Setting Validate Host");
        Error('trace: %1', R);
    end;
}
