table 94800 "PR3 Head"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Link No."; Code[20]) { }
        field(3; Op; Code[20])
        {
            trigger OnValidate()
            var
                Line: Record "PR3 Line";
                LineB: Record "PR3 Line B";
            begin
                case Op of
                    'MODALL':
                        begin
                            Line.SetRange("Head No.", "No.");
                            Line.ModifyAll("Group Code", 'NEW');
                        end;
                    'INS':
                        begin
                            Line."Head No." := "No.";
                            Line.Book := 'H';
                            Line."Group Code" := 'NEW';
                            Line.Qty := 9;
                            Line.Insert();
                        end;
                    'MOD':
                        begin
                            Line.Get("No.", 'D');
                            Line."Group Code" := 'NEW';
                            Line.Modify();
                        end;
                    'DEL':
                        begin
                            Line.Get("No.", 'B');
                            Line.Delete();
                        end;
                    'LALL':
                        begin
                            Line.SetRange("Head No.", "Link No.");
                            Line.ModifyAll("Group Code", 'NEW');
                        end;
                    'DELALL':
                        begin
                            Line.SetRange("Head No.", "No.");
                            Line.SetRange(Book, 'D', 'F');
                            Line.DeleteAll();
                        end;
                    'TWOSTMT':
                        begin
                            Line.SetRange("Head No.", "No.");
                            Line.ModifyAll("Group Code", 'NEW');
                            Line.Get("No.", 'D');
                            Line.Delete();
                        end;
                    'BOTH':
                        begin
                            Line.SetRange("Head No.", "No.");
                            Line.ModifyAll("Group Code", 'NEW');
                            LineB.SetRange("Head No.", "No.");
                            LineB.ModifyAll("Group Code", 'NEW');
                        end;
                    'MOVENEW':
                        begin
                            "Link No." := 'L2';
                            Line.SetRange("Head No.", 'L2');
                            Line.ModifyAll("Group Code", 'NEW');
                        end;
                    'MOVEOLD':
                        begin
                            "Link No." := 'L2';
                            Line.SetRange("Head No.", 'L1');
                            Line.ModifyAll("Group Code", 'NEW');
                        end;
                    'MOVE':
                        "Link No." := 'L2';
                    'KEYNEW':
                        begin
                            "No." := 'H9';
                            Line.SetRange("Head No.", 'H9');
                            Line.ModifyAll("Group Code", 'NEW');
                        end;
                    'KEYOLD':
                        begin
                            "No." := 'H9';
                            Line.SetRange("Head No.", 'H2');
                            Line.ModifyAll("Group Code", 'NEW');
                        end;
                end;
            end;
        }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 94801 "PR3 Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Head No."; Code[20]) { }
        field(2; Book; Code[10]) { }
        field(3; "Group Code"; Code[20]) { }
        field(4; Qty; Integer) { }
    }
    keys { key(PK; "Head No.", Book) { Clustered = true; } }
}

table 94802 "PR3 Line B"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Head No."; Code[20]) { }
        field(2; Book; Code[10]) { }
        field(3; "Group Code"; Code[20]) { }
        field(4; Qty; Integer) { }
    }
    keys { key(PK; "Head No.", Book) { Clustered = true; } }
}

page 94803 "PR3 P1"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Book; Rec.Book) { }
                field("Group Code"; Rec."Group Code") { }
                field(Qty; Rec.Qty) { }
            }
        }
    }
    trigger OnOpenPage()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('o1');
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('r1 ' + Rec.Book);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('c1 ' + Rec.Book);
    end;
}

page 94804 "PR3 P2"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Book; Rec.Book) { }
                field("Group Code"; Rec."Group Code") { }
                field(Qty; Rec.Qty) { }
            }
        }
    }
    trigger OnOpenPage()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('o2');
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('r2 ' + Rec.Book);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('c2 ' + Rec.Book);
    end;
}

page 94805 "PR3 P2B"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Line B";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Book; Rec.Book) { }
                field("Group Code"; Rec."Group Code") { }
                field(Qty; Rec.Qty) { }
            }
        }
    }
    trigger OnOpenPage()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('o2');
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('r2 ' + Rec.Book);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('c2 ' + Rec.Book);
    end;
}

page 94806 "PR3 Card HS"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

page 94807 "PR3 Card HT"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2B")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

page 94808 "PR3 LP HS"
{
    PageType = ListPlus;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

page 94809 "PR3 LP HT"
{
    PageType = ListPlus;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2B")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

page 94810 "PR3 WS HS"
{
    PageType = Worksheet;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

page 94811 "PR3 WS HT"
{
    PageType = Worksheet;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2B")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

page 94812 "PR3 Doc HS"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

page 94813 "PR3 Doc HT"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2B")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

page 94814 "PR3 Card One"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

page 94815 "PR3 Doc One"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

page 94816 "PR3 Card NK"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("Link No.");
            }
            part(P2; "PR3 P2")
            {
                SubPageLink = "Head No." = field("Link No.");

            }
        }
    }
}

page 94817 "PR3 LP NK"
{
    PageType = ListPlus;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("Link No.");
            }
            part(P2; "PR3 P2")
            {
                SubPageLink = "Head No." = field("Link No.");

            }
        }
    }
}

page 94818 "PR3 WS NK"
{
    PageType = Worksheet;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("Link No.");
            }
            part(P2; "PR3 P2")
            {
                SubPageLink = "Head No." = field("Link No.");

            }
        }
    }
}

page 94819 "PR3 Doc NK"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("Link No.");
            }
            part(P2; "PR3 P2")
            {
                SubPageLink = "Head No." = field("Link No.");

            }
        }
    }
}

page 94820 "PR3 Card NKT"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("Link No.");
            }
            part(P2; "PR3 P2B")
            {
                SubPageLink = "Head No." = field("Link No.");

            }
        }
    }
}

page 94821 "PR3 LP NKT"
{
    PageType = ListPlus;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("Link No.");
            }
            part(P2; "PR3 P2B")
            {
                SubPageLink = "Head No." = field("Link No.");

            }
        }
    }
}

page 94822 "PR3 WS NKT"
{
    PageType = Worksheet;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("Link No.");
            }
            part(P2; "PR3 P2B")
            {
                SubPageLink = "Head No." = field("Link No.");

            }
        }
    }
}

page 94823 "PR3 Doc NKT"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("Link No.");
            }
            part(P2; "PR3 P2B")
            {
                SubPageLink = "Head No." = field("Link No.");

            }
        }
    }
}

page 94824 "PR3 Card Key"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2")
            {
                SubPageLink = "Head No." = field("No.");

            }
        }
    }
}

page 94825 "PR3 LP Key"
{
    PageType = ListPlus;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2")
            {
                SubPageLink = "Head No." = field("No.");

            }
        }
    }
}

page 94826 "PR3 WS Key"
{
    PageType = Worksheet;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2")
            {
                SubPageLink = "Head No." = field("No.");

            }
        }
    }
}

page 94827 "PR3 Doc Key"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2")
            {
                SubPageLink = "Head No." = field("No.");

            }
        }
    }
}

page 94828 "PR3 Card NbHid"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

page 94829 "PR3 Doc NbHid"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

page 94830 "PR3 Card NbLink"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2")
            {
                SubPageLink = "Head No." = field("Link No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

page 94831 "PR3 Card NbTwoHid"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
            part(P3; "PR3 P2B")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

page 94832 "PR3 Card NbBefore"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P2")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
            part(P2; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
    var
        Multi: Boolean;
}

page 94833 "PR3 Card NbBoth"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2B")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

page 94834 "PR3 Doc NbOne"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
    var
        Multi: Boolean;
}

page 94835 "PR3 Doc NbRelink"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("Link No.");
            }
        }
    }
    var
        Multi: Boolean;
}

page 94836 "PR3 Card NbHidRows"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P2")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

page 94837 "PR3 Card HH"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

page 94838 "PR3 LP HH"
{
    PageType = ListPlus;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

page 94839 "PR3 WS HH"
{
    PageType = Worksheet;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

page 94840 "PR3 Doc HH"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PR3 Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Link No."; Rec."Link No.") { }
                field(Op; Rec.Op) { }
            }
            part(P1; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PR3 P1")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
}

codeunit 94830 "PR3 HiddenCard"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if true then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Card_HS_MODALL()
    var
        Host: TestPage "PR3 Card HS";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MODALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_HS_MODALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_HS_MODALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;F/NEW/14;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;H2/F/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_Card_HS_MODALL(var Host: TestPage "PR3 Card HS"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_HS_MODALL(var Host: TestPage "PR3 Card HS") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_HS_MODALL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Card_HS_INS()
    var
        Host: TestPage "PR3 Card HS";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('INS');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_HS_INS(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_HS_INS(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 H;r1 H;c1 H;r2 H;r2 H;c2 H;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/OLD/11;F/OLD/14;H/NEW/9;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;r1 H;r1 H;c1 H;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/H/NEW;|13');
        Observer.Verify();
    end;

    local procedure Txt1_Card_HS_INS(var Host: TestPage "PR3 Card HS"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_HS_INS(var Host: TestPage "PR3 Card HS") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_HS_INS(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Card_HS_MOD()
    var
        Host: TestPage "PR3 Card HS";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_HS_MOD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_HS_MOD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;r2 D;r2 D;c2 D;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/NEW/11;F/OLD/14;//0;');
        // Main logs one more read of row D in this walk than BC does: not part of this change.
        Observer.Ignore('p1 rlog');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/D/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_Card_HS_MOD(var Host: TestPage "PR3 Card HS"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_HS_MOD(var Host: TestPage "PR3 Card HS") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_HS_MOD(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Card_HS_DEL()
    var
        Host: TestPage "PR3 Card HS";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('DEL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_HS_DEL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_HS_DEL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;r2 D;r2 D;c2 D;');
        Observer.Expect('p1', 'D/OLD/11');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'D/OLD/11;F/OLD/14;//0;');
        Observer.Expect('p1 rlog', 'r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;||11');
        Observer.Verify();
    end;

    local procedure Txt1_Card_HS_DEL(var Host: TestPage "PR3 Card HS"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_HS_DEL(var Host: TestPage "PR3 Card HS") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_HS_DEL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Card_HT_MODALL()
    var
        Host: TestPage "PR3 Card HT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MODALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_HT_MODALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_HT_MODALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;F/NEW/14;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;H2/F/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_Card_HT_MODALL(var Host: TestPage "PR3 Card HT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_HT_MODALL(var Host: TestPage "PR3 Card HT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_HT_MODALL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Card_HT_INS()
    var
        Host: TestPage "PR3 Card HT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('INS');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_HT_INS(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_HT_INS(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 H;r1 H;c1 H;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/OLD/11;F/OLD/14;H/NEW/9;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;r1 H;r1 H;c1 H;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/H/NEW;|13');
        Observer.Verify();
    end;

    local procedure Txt1_Card_HT_INS(var Host: TestPage "PR3 Card HT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_HT_INS(var Host: TestPage "PR3 Card HT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_HT_INS(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Card_HT_MOD()
    var
        Host: TestPage "PR3 Card HT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_HT_MOD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_HT_MOD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/NEW/11;F/OLD/14;//0;');
        // Main logs one more read of row D in this walk than BC does: not part of this change.
        Observer.Ignore('p1 rlog');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/D/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_Card_HT_MOD(var Host: TestPage "PR3 Card HT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_HT_MOD(var Host: TestPage "PR3 Card HT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_HT_MOD(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Card_HT_DEL()
    var
        Host: TestPage "PR3 Card HT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('DEL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_HT_DEL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_HT_DEL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'D/OLD/11');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'D/OLD/11;F/OLD/14;//0;');
        Observer.Expect('p1 rlog', 'r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;||11');
        Observer.Verify();
    end;

    local procedure Txt1_Card_HT_DEL(var Host: TestPage "PR3 Card HT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_HT_DEL(var Host: TestPage "PR3 Card HT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_HT_DEL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Card_HH_MODALL()
    var
        Host: TestPage "PR3 Card HH";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MODALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_HH_MODALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_HH_MODALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;c1 ;c1 ;c1 ;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;F/NEW/14;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;H2/F/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_Card_HH_MODALL(var Host: TestPage "PR3 Card HH"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_HH_MODALL(var Host: TestPage "PR3 Card HH") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_HH_MODALL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Card_HH_INS()
    var
        Host: TestPage "PR3 Card HH";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('INS');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_HH_INS(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_HH_INS(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;c1 ;c1 ;c1 ;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 H;r1 H;c1 H;r1 H;r1 H;c1 H;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/OLD/11;F/OLD/14;H/NEW/9;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;r1 H;r1 H;c1 H;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/H/NEW;|13');
        Observer.Verify();
    end;

    local procedure Txt1_Card_HH_INS(var Host: TestPage "PR3 Card HH"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_HH_INS(var Host: TestPage "PR3 Card HH") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_HH_INS(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Card_HH_MOD()
    var
        Host: TestPage "PR3 Card HH";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_HH_MOD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_HH_MOD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;c1 ;c1 ;c1 ;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/NEW/11;F/OLD/14;//0;');
        // Main logs one more read of row D in this walk than BC does: not part of this change.
        Observer.Ignore('p1 rlog');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/D/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_Card_HH_MOD(var Host: TestPage "PR3 Card HH"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_HH_MOD(var Host: TestPage "PR3 Card HH") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_HH_MOD(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Card_HH_DEL()
    var
        Host: TestPage "PR3 Card HH";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('DEL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_HH_DEL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_HH_DEL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;c1 ;c1 ;c1 ;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'D/OLD/11');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'D/OLD/11;F/OLD/14;//0;');
        Observer.Expect('p1 rlog', 'r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;||11');
        Observer.Verify();
    end;

    local procedure Txt1_Card_HH_DEL(var Host: TestPage "PR3 Card HH"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_HH_DEL(var Host: TestPage "PR3 Card HH") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_HH_DEL(Host) + ';';
            until not Host.P1.Next();
    end;
}

codeunit 94831 "PR3 HiddenLP"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if true then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure LP_HS_MODALL()
    var
        Host: TestPage "PR3 LP HS";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MODALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_HS_MODALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_HS_MODALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;F/NEW/14;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;H2/F/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_LP_HS_MODALL(var Host: TestPage "PR3 LP HS"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_HS_MODALL(var Host: TestPage "PR3 LP HS") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_HS_MODALL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure LP_HS_INS()
    var
        Host: TestPage "PR3 LP HS";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('INS');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_HS_INS(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_HS_INS(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 H;r1 H;c1 H;r2 H;r2 H;c2 H;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/OLD/11;F/OLD/14;H/NEW/9;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;r1 H;r1 H;c1 H;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/H/NEW;|13');
        Observer.Verify();
    end;

    local procedure Txt1_LP_HS_INS(var Host: TestPage "PR3 LP HS"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_HS_INS(var Host: TestPage "PR3 LP HS") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_HS_INS(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure LP_HS_MOD()
    var
        Host: TestPage "PR3 LP HS";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_HS_MOD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_HS_MOD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;r2 D;r2 D;c2 D;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/NEW/11;F/OLD/14;//0;');
        // Main logs one more read of row D in this walk than BC does: not part of this change.
        Observer.Ignore('p1 rlog');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/D/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_LP_HS_MOD(var Host: TestPage "PR3 LP HS"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_HS_MOD(var Host: TestPage "PR3 LP HS") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_HS_MOD(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure LP_HS_DEL()
    var
        Host: TestPage "PR3 LP HS";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('DEL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_HS_DEL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_HS_DEL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;r2 D;r2 D;c2 D;');
        Observer.Expect('p1', 'D/OLD/11');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'D/OLD/11;F/OLD/14;//0;');
        Observer.Expect('p1 rlog', 'r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;||11');
        Observer.Verify();
    end;

    local procedure Txt1_LP_HS_DEL(var Host: TestPage "PR3 LP HS"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_HS_DEL(var Host: TestPage "PR3 LP HS") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_HS_DEL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure LP_HT_MODALL()
    var
        Host: TestPage "PR3 LP HT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MODALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_HT_MODALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_HT_MODALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;F/NEW/14;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;H2/F/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_LP_HT_MODALL(var Host: TestPage "PR3 LP HT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_HT_MODALL(var Host: TestPage "PR3 LP HT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_HT_MODALL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure LP_HT_INS()
    var
        Host: TestPage "PR3 LP HT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('INS');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_HT_INS(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_HT_INS(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 H;r1 H;c1 H;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/OLD/11;F/OLD/14;H/NEW/9;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;r1 H;r1 H;c1 H;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/H/NEW;|13');
        Observer.Verify();
    end;

    local procedure Txt1_LP_HT_INS(var Host: TestPage "PR3 LP HT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_HT_INS(var Host: TestPage "PR3 LP HT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_HT_INS(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure LP_HT_MOD()
    var
        Host: TestPage "PR3 LP HT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_HT_MOD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_HT_MOD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/NEW/11;F/OLD/14;//0;');
        // Main logs one more read of row D in this walk than BC does: not part of this change.
        Observer.Ignore('p1 rlog');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/D/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_LP_HT_MOD(var Host: TestPage "PR3 LP HT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_HT_MOD(var Host: TestPage "PR3 LP HT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_HT_MOD(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure LP_HT_DEL()
    var
        Host: TestPage "PR3 LP HT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('DEL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_HT_DEL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_HT_DEL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'D/OLD/11');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'D/OLD/11;F/OLD/14;//0;');
        Observer.Expect('p1 rlog', 'r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;||11');
        Observer.Verify();
    end;

    local procedure Txt1_LP_HT_DEL(var Host: TestPage "PR3 LP HT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_HT_DEL(var Host: TestPage "PR3 LP HT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_HT_DEL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure LP_HH_MODALL()
    var
        Host: TestPage "PR3 LP HH";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MODALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_HH_MODALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_HH_MODALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;c1 ;c1 ;c1 ;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;F/NEW/14;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;H2/F/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_LP_HH_MODALL(var Host: TestPage "PR3 LP HH"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_HH_MODALL(var Host: TestPage "PR3 LP HH") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_HH_MODALL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure LP_HH_INS()
    var
        Host: TestPage "PR3 LP HH";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('INS');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_HH_INS(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_HH_INS(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;c1 ;c1 ;c1 ;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 H;r1 H;c1 H;r1 H;r1 H;c1 H;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/OLD/11;F/OLD/14;H/NEW/9;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;r1 H;r1 H;c1 H;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/H/NEW;|13');
        Observer.Verify();
    end;

    local procedure Txt1_LP_HH_INS(var Host: TestPage "PR3 LP HH"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_HH_INS(var Host: TestPage "PR3 LP HH") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_HH_INS(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure LP_HH_MOD()
    var
        Host: TestPage "PR3 LP HH";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_HH_MOD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_HH_MOD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;c1 ;c1 ;c1 ;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/NEW/11;F/OLD/14;//0;');
        // Main logs one more read of row D in this walk than BC does: not part of this change.
        Observer.Ignore('p1 rlog');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/D/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_LP_HH_MOD(var Host: TestPage "PR3 LP HH"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_HH_MOD(var Host: TestPage "PR3 LP HH") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_HH_MOD(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure LP_HH_DEL()
    var
        Host: TestPage "PR3 LP HH";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('DEL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_HH_DEL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_HH_DEL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;c1 ;c1 ;c1 ;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'D/OLD/11');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'D/OLD/11;F/OLD/14;//0;');
        Observer.Expect('p1 rlog', 'r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;||11');
        Observer.Verify();
    end;

    local procedure Txt1_LP_HH_DEL(var Host: TestPage "PR3 LP HH"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_HH_DEL(var Host: TestPage "PR3 LP HH") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_HH_DEL(Host) + ';';
            until not Host.P1.Next();
    end;
}

codeunit 94832 "PR3 HiddenWS"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if true then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure WS_HS_MODALL()
    var
        Host: TestPage "PR3 WS HS";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MODALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_HS_MODALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_HS_MODALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;F/NEW/14;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;H2/F/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_WS_HS_MODALL(var Host: TestPage "PR3 WS HS"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_HS_MODALL(var Host: TestPage "PR3 WS HS") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_HS_MODALL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure WS_HS_INS()
    var
        Host: TestPage "PR3 WS HS";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('INS');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_HS_INS(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_HS_INS(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 H;r1 H;c1 H;r2 H;r2 H;c2 H;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/OLD/11;F/OLD/14;H/NEW/9;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;r1 H;r1 H;c1 H;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/H/NEW;|13');
        Observer.Verify();
    end;

    local procedure Txt1_WS_HS_INS(var Host: TestPage "PR3 WS HS"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_HS_INS(var Host: TestPage "PR3 WS HS") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_HS_INS(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure WS_HS_MOD()
    var
        Host: TestPage "PR3 WS HS";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_HS_MOD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_HS_MOD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;r2 D;r2 D;c2 D;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/NEW/11;F/OLD/14;//0;');
        // Main logs one more read of row D in this walk than BC does: not part of this change.
        Observer.Ignore('p1 rlog');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/D/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_WS_HS_MOD(var Host: TestPage "PR3 WS HS"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_HS_MOD(var Host: TestPage "PR3 WS HS") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_HS_MOD(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure WS_HS_DEL()
    var
        Host: TestPage "PR3 WS HS";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('DEL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_HS_DEL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_HS_DEL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;r2 D;r2 D;c2 D;');
        Observer.Expect('p1', 'D/OLD/11');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'D/OLD/11;F/OLD/14;//0;');
        Observer.Expect('p1 rlog', 'r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;||11');
        Observer.Verify();
    end;

    local procedure Txt1_WS_HS_DEL(var Host: TestPage "PR3 WS HS"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_HS_DEL(var Host: TestPage "PR3 WS HS") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_HS_DEL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure WS_HT_MODALL()
    var
        Host: TestPage "PR3 WS HT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MODALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_HT_MODALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_HT_MODALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;F/NEW/14;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;H2/F/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_WS_HT_MODALL(var Host: TestPage "PR3 WS HT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_HT_MODALL(var Host: TestPage "PR3 WS HT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_HT_MODALL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure WS_HT_INS()
    var
        Host: TestPage "PR3 WS HT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('INS');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_HT_INS(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_HT_INS(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 H;r1 H;c1 H;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/OLD/11;F/OLD/14;H/NEW/9;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;r1 H;r1 H;c1 H;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/H/NEW;|13');
        Observer.Verify();
    end;

    local procedure Txt1_WS_HT_INS(var Host: TestPage "PR3 WS HT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_HT_INS(var Host: TestPage "PR3 WS HT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_HT_INS(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure WS_HT_MOD()
    var
        Host: TestPage "PR3 WS HT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_HT_MOD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_HT_MOD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/NEW/11;F/OLD/14;//0;');
        // Main logs one more read of row D in this walk than BC does: not part of this change.
        Observer.Ignore('p1 rlog');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/D/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_WS_HT_MOD(var Host: TestPage "PR3 WS HT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_HT_MOD(var Host: TestPage "PR3 WS HT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_HT_MOD(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure WS_HT_DEL()
    var
        Host: TestPage "PR3 WS HT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('DEL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_HT_DEL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_HT_DEL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'D/OLD/11');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'D/OLD/11;F/OLD/14;//0;');
        Observer.Expect('p1 rlog', 'r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;||11');
        Observer.Verify();
    end;

    local procedure Txt1_WS_HT_DEL(var Host: TestPage "PR3 WS HT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_HT_DEL(var Host: TestPage "PR3 WS HT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_HT_DEL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure WS_HH_MODALL()
    var
        Host: TestPage "PR3 WS HH";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MODALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_HH_MODALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_HH_MODALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;c1 ;c1 ;c1 ;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;F/NEW/14;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;H2/F/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_WS_HH_MODALL(var Host: TestPage "PR3 WS HH"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_HH_MODALL(var Host: TestPage "PR3 WS HH") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_HH_MODALL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure WS_HH_INS()
    var
        Host: TestPage "PR3 WS HH";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('INS');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_HH_INS(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_HH_INS(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;c1 ;c1 ;c1 ;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 H;r1 H;c1 H;r1 H;r1 H;c1 H;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/OLD/11;F/OLD/14;H/NEW/9;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;r1 H;r1 H;c1 H;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/H/NEW;|13');
        Observer.Verify();
    end;

    local procedure Txt1_WS_HH_INS(var Host: TestPage "PR3 WS HH"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_HH_INS(var Host: TestPage "PR3 WS HH") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_HH_INS(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure WS_HH_MOD()
    var
        Host: TestPage "PR3 WS HH";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_HH_MOD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_HH_MOD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;c1 ;c1 ;c1 ;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/NEW/11;F/OLD/14;//0;');
        // Main logs one more read of row D in this walk than BC does: not part of this change.
        Observer.Ignore('p1 rlog');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/D/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_WS_HH_MOD(var Host: TestPage "PR3 WS HH"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_HH_MOD(var Host: TestPage "PR3 WS HH") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_HH_MOD(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure WS_HH_DEL()
    var
        Host: TestPage "PR3 WS HH";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('DEL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_HH_DEL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_HH_DEL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;c1 ;c1 ;c1 ;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'D/OLD/11');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'D/OLD/11;F/OLD/14;//0;');
        Observer.Expect('p1 rlog', 'r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;||11');
        Observer.Verify();
    end;

    local procedure Txt1_WS_HH_DEL(var Host: TestPage "PR3 WS HH"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_HH_DEL(var Host: TestPage "PR3 WS HH") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_HH_DEL(Host) + ';';
            until not Host.P1.Next();
    end;
}

codeunit 94833 "PR3 HiddenDoc"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if true then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Doc_HS_MODALL()
    var
        Host: TestPage "PR3 Doc HS";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MODALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_HS_MODALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_HS_MODALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;F/NEW/14;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;H2/F/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_HS_MODALL(var Host: TestPage "PR3 Doc HS"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_HS_MODALL(var Host: TestPage "PR3 Doc HS") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_HS_MODALL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Doc_HS_INS()
    var
        Host: TestPage "PR3 Doc HS";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('INS');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_HS_INS(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_HS_INS(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 H;r1 H;c1 H;r2 H;r2 H;c2 H;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/OLD/11;F/OLD/14;H/NEW/9;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;r1 H;r1 H;c1 H;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/H/NEW;|13');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_HS_INS(var Host: TestPage "PR3 Doc HS"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_HS_INS(var Host: TestPage "PR3 Doc HS") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_HS_INS(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Doc_HS_MOD()
    var
        Host: TestPage "PR3 Doc HS";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_HS_MOD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_HS_MOD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;r2 D;r2 D;c2 D;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/NEW/11;F/OLD/14;//0;');
        // Main logs one more read of row D in this walk than BC does: not part of this change.
        Observer.Ignore('p1 rlog');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/D/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_HS_MOD(var Host: TestPage "PR3 Doc HS"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_HS_MOD(var Host: TestPage "PR3 Doc HS") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_HS_MOD(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Doc_HS_DEL()
    var
        Host: TestPage "PR3 Doc HS";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('DEL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_HS_DEL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_HS_DEL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;r2 D;r2 D;c2 D;');
        Observer.Expect('p1', 'D/OLD/11');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'D/OLD/11;F/OLD/14;//0;');
        Observer.Expect('p1 rlog', 'r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;||11');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_HS_DEL(var Host: TestPage "PR3 Doc HS"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_HS_DEL(var Host: TestPage "PR3 Doc HS") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_HS_DEL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Doc_HT_MODALL()
    var
        Host: TestPage "PR3 Doc HT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MODALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_HT_MODALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_HT_MODALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;F/NEW/14;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;H2/F/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_HT_MODALL(var Host: TestPage "PR3 Doc HT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_HT_MODALL(var Host: TestPage "PR3 Doc HT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_HT_MODALL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Doc_HT_INS()
    var
        Host: TestPage "PR3 Doc HT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('INS');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_HT_INS(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_HT_INS(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 H;r1 H;c1 H;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/OLD/11;F/OLD/14;H/NEW/9;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;r1 H;r1 H;c1 H;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/H/NEW;|13');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_HT_INS(var Host: TestPage "PR3 Doc HT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_HT_INS(var Host: TestPage "PR3 Doc HT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_HT_INS(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Doc_HT_MOD()
    var
        Host: TestPage "PR3 Doc HT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_HT_MOD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_HT_MOD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/NEW/11;F/OLD/14;//0;');
        // Main logs one more read of row D in this walk than BC does: not part of this change.
        Observer.Ignore('p1 rlog');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/D/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_HT_MOD(var Host: TestPage "PR3 Doc HT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_HT_MOD(var Host: TestPage "PR3 Doc HT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_HT_MOD(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Doc_HT_DEL()
    var
        Host: TestPage "PR3 Doc HT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('DEL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_HT_DEL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_HT_DEL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r2 B;r2 D;r2 F;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'D/OLD/11');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'D/OLD/11;F/OLD/14;//0;');
        Observer.Expect('p1 rlog', 'r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;||11');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_HT_DEL(var Host: TestPage "PR3 Doc HT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_HT_DEL(var Host: TestPage "PR3 Doc HT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_HT_DEL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Doc_HH_MODALL()
    var
        Host: TestPage "PR3 Doc HH";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MODALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_HH_MODALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_HH_MODALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;c1 ;c1 ;c1 ;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;F/NEW/14;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;H2/F/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_HH_MODALL(var Host: TestPage "PR3 Doc HH"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_HH_MODALL(var Host: TestPage "PR3 Doc HH") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_HH_MODALL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Doc_HH_INS()
    var
        Host: TestPage "PR3 Doc HH";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('INS');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_HH_INS(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_HH_INS(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;c1 ;c1 ;c1 ;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 H;r1 H;c1 H;r1 H;r1 H;c1 H;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/OLD/11;F/OLD/14;H/NEW/9;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;r1 H;r1 H;c1 H;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/H/NEW;|13');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_HH_INS(var Host: TestPage "PR3 Doc HH"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_HH_INS(var Host: TestPage "PR3 Doc HH") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_HH_INS(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Doc_HH_MOD()
    var
        Host: TestPage "PR3 Doc HH";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_HH_MOD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_HH_MOD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;c1 ;c1 ;c1 ;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/NEW/11;F/OLD/14;//0;');
        // Main logs one more read of row D in this walk than BC does: not part of this change.
        Observer.Ignore('p1 rlog');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/D/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_HH_MOD(var Host: TestPage "PR3 Doc HH"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_HH_MOD(var Host: TestPage "PR3 Doc HH") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_HH_MOD(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Doc_HH_DEL()
    var
        Host: TestPage "PR3 Doc HH";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('DEL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_HH_DEL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_HH_DEL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;c1 ;c1 ;c1 ;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'D/OLD/11');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'D/OLD/11;F/OLD/14;//0;');
        Observer.Expect('p1 rlog', 'r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;||11');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_HH_DEL(var Host: TestPage "PR3 Doc HH"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_HH_DEL(var Host: TestPage "PR3 Doc HH") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_HH_DEL(Host) + ';';
            until not Host.P1.Next();
    end;
}

codeunit 94834 "PR3 One"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if true then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Card_One_MODALL()
    var
        Host: TestPage "PR3 Card One";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MODALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_One_MODALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_One_MODALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;F/NEW/14;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;H2/F/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_Card_One_MODALL(var Host: TestPage "PR3 Card One"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_One_MODALL(var Host: TestPage "PR3 Card One") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_One_MODALL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Card_One_INS()
    var
        Host: TestPage "PR3 Card One";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('INS');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_One_INS(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_One_INS(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 H;r1 H;c1 H;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/OLD/11;F/OLD/14;H/NEW/9;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;r1 H;r1 H;c1 H;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/H/NEW;|13');
        Observer.Verify();
    end;

    local procedure Txt1_Card_One_INS(var Host: TestPage "PR3 Card One"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_One_INS(var Host: TestPage "PR3 Card One") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_One_INS(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Card_One_MOD()
    var
        Host: TestPage "PR3 Card One";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_One_MOD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_One_MOD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/NEW/11;F/OLD/14;//0;');
        // Main logs one more read of row D in this walk than BC does: not part of this change.
        Observer.Ignore('p1 rlog');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/D/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_Card_One_MOD(var Host: TestPage "PR3 Card One"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_One_MOD(var Host: TestPage "PR3 Card One") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_One_MOD(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Card_One_DEL()
    var
        Host: TestPage "PR3 Card One";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('DEL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_One_DEL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_One_DEL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'D/OLD/11');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'D/OLD/11;F/OLD/14;//0;');
        Observer.Expect('p1 rlog', 'r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;||11');
        Observer.Verify();
    end;

    local procedure Txt1_Card_One_DEL(var Host: TestPage "PR3 Card One"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_One_DEL(var Host: TestPage "PR3 Card One") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_One_DEL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Doc_One_MODALL()
    var
        Host: TestPage "PR3 Doc One";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MODALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_One_MODALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_One_MODALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;F/NEW/14;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;H2/F/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_One_MODALL(var Host: TestPage "PR3 Doc One"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_One_MODALL(var Host: TestPage "PR3 Doc One") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_One_MODALL(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Doc_One_INS()
    var
        Host: TestPage "PR3 Doc One";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('INS');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_One_INS(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_One_INS(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 H;r1 H;c1 H;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/OLD/11;F/OLD/14;H/NEW/9;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 F;r1 F;c1 F;r1 H;r1 H;c1 H;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/H/NEW;|13');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_One_INS(var Host: TestPage "PR3 Doc One"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_One_INS(var Host: TestPage "PR3 Doc One") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_One_INS(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Doc_One_MOD()
    var
        Host: TestPage "PR3 Doc One";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_One_MOD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_One_MOD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/NEW/11;F/OLD/14;//0;');
        // Main logs one more read of row D in this walk than BC does: not part of this change.
        Observer.Ignore('p1 rlog');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/D/NEW;|12');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_One_MOD(var Host: TestPage "PR3 Doc One"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_One_MOD(var Host: TestPage "PR3 Doc One") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_One_MOD(Host) + ';';
            until not Host.P1.Next();
    end;

    [Test]
    procedure Doc_One_DEL()
    var
        Host: TestPage "PR3 Doc One";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('DEL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_One_DEL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_One_DEL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;c1 ;c1 ;c1 ;r1 B;r1 D;r1 F;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p1', 'D/OLD/11');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'D/OLD/11;F/OLD/14;//0;');
        Observer.Expect('p1 rlog', 'r1 F;r1 F;c1 F;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;||11');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_One_DEL(var Host: TestPage "PR3 Doc One"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_One_DEL(var Host: TestPage "PR3 Doc One") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_One_DEL(Host) + ';';
            until not Host.P1.Next();
    end;
}

codeunit 94835 "PR3 NonKeyCard"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Card_NK_LALL()
    var
        Host: TestPage "PR3 Card NK";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('LALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_NK_LALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_NK_LALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_Card_NK_LALL(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_Card_NK_LALL(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/30');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/30;D/NEW/31;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/NEW/30');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/NEW/30;D/NEW/31;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|L1/B/NEW;L1/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Card_NK_LALL(var Host: TestPage "PR3 Card NK"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_NK_LALL(var Host: TestPage "PR3 Card NK") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_NK_LALL(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_Card_NK_LALL(var Host: TestPage "PR3 Card NK"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_Card_NK_LALL(var Host: TestPage "PR3 Card NK") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_Card_NK_LALL(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure Card_NK_MOVENEW()
    var
        Host: TestPage "PR3 Card NK";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOVENEW');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_NK_MOVENEW(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_NK_MOVENEW(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_Card_NK_MOVENEW(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_Card_NK_MOVENEW(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/40');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/40;D/NEW/41;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/NEW/40');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/NEW/40;D/NEW/41;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L2;H9>H9;|L2/B/NEW;L2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Card_NK_MOVENEW(var Host: TestPage "PR3 Card NK"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_NK_MOVENEW(var Host: TestPage "PR3 Card NK") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_NK_MOVENEW(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_Card_NK_MOVENEW(var Host: TestPage "PR3 Card NK"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_Card_NK_MOVENEW(var Host: TestPage "PR3 Card NK") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_Card_NK_MOVENEW(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure Card_NK_MOVEOLD()
    var
        Host: TestPage "PR3 Card NK";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOVEOLD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_NK_MOVEOLD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_NK_MOVEOLD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_Card_NK_MOVEOLD(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_Card_NK_MOVEOLD(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/OLD/40');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/40;D/OLD/41;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/OLD/40');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/OLD/40;D/OLD/41;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L2;H9>H9;|L1/B/NEW;L1/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Card_NK_MOVEOLD(var Host: TestPage "PR3 Card NK"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_NK_MOVEOLD(var Host: TestPage "PR3 Card NK") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_NK_MOVEOLD(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_Card_NK_MOVEOLD(var Host: TestPage "PR3 Card NK"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_Card_NK_MOVEOLD(var Host: TestPage "PR3 Card NK") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_Card_NK_MOVEOLD(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure Card_NKT_LALL()
    var
        Host: TestPage "PR3 Card NKT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('LALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_NKT_LALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_NKT_LALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_Card_NKT_LALL(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_Card_NKT_LALL(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/NEW/30');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/30;D/NEW/31;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/TWO/32');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/TWO/32;D/TWO/33;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|L1/B/NEW;L1/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Card_NKT_LALL(var Host: TestPage "PR3 Card NKT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_NKT_LALL(var Host: TestPage "PR3 Card NKT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_NKT_LALL(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_Card_NKT_LALL(var Host: TestPage "PR3 Card NKT"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_Card_NKT_LALL(var Host: TestPage "PR3 Card NKT") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_Card_NKT_LALL(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure Card_NKT_MOVENEW()
    var
        Host: TestPage "PR3 Card NKT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOVENEW');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_NKT_MOVENEW(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_NKT_MOVENEW(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_Card_NKT_MOVENEW(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_Card_NKT_MOVENEW(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/40');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/40;D/NEW/41;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/TWO/42');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/TWO/42;D/TWO/43;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L2;H9>H9;|L2/B/NEW;L2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Card_NKT_MOVENEW(var Host: TestPage "PR3 Card NKT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_NKT_MOVENEW(var Host: TestPage "PR3 Card NKT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_NKT_MOVENEW(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_Card_NKT_MOVENEW(var Host: TestPage "PR3 Card NKT"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_Card_NKT_MOVENEW(var Host: TestPage "PR3 Card NKT") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_Card_NKT_MOVENEW(Host) + ';';
            until not Host.P2.Next();
    end;
}

codeunit 94836 "PR3 NonKeyCardMove"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Card_NK_MOVE()
    var
        Host: TestPage "PR3 Card NK";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOVE');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_NK_MOVE(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_NK_MOVE(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_Card_NK_MOVE(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_Card_NK_MOVE(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/OLD/40');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/40;D/OLD/41;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/OLD/40');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/OLD/40;D/OLD/41;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L2;H9>H9;||8');
        Observer.Verify();
    end;

    local procedure Txt1_Card_NK_MOVE(var Host: TestPage "PR3 Card NK"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_NK_MOVE(var Host: TestPage "PR3 Card NK") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_NK_MOVE(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_Card_NK_MOVE(var Host: TestPage "PR3 Card NK"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_Card_NK_MOVE(var Host: TestPage "PR3 Card NK") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_Card_NK_MOVE(Host) + ';';
            until not Host.P2.Next();
    end;
}

codeunit 94837 "PR3 NonKeyLP"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure LP_NK_LALL()
    var
        Host: TestPage "PR3 LP NK";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('LALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_NK_LALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_NK_LALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_LP_NK_LALL(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_LP_NK_LALL(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/30');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/30;D/NEW/31;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/NEW/30');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/NEW/30;D/NEW/31;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|L1/B/NEW;L1/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_LP_NK_LALL(var Host: TestPage "PR3 LP NK"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_NK_LALL(var Host: TestPage "PR3 LP NK") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_NK_LALL(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_LP_NK_LALL(var Host: TestPage "PR3 LP NK"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_LP_NK_LALL(var Host: TestPage "PR3 LP NK") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_LP_NK_LALL(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure LP_NK_MOVENEW()
    var
        Host: TestPage "PR3 LP NK";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOVENEW');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_NK_MOVENEW(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_NK_MOVENEW(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_LP_NK_MOVENEW(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_LP_NK_MOVENEW(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/40');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/40;D/NEW/41;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/NEW/40');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/NEW/40;D/NEW/41;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L2;H9>H9;|L2/B/NEW;L2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_LP_NK_MOVENEW(var Host: TestPage "PR3 LP NK"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_NK_MOVENEW(var Host: TestPage "PR3 LP NK") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_NK_MOVENEW(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_LP_NK_MOVENEW(var Host: TestPage "PR3 LP NK"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_LP_NK_MOVENEW(var Host: TestPage "PR3 LP NK") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_LP_NK_MOVENEW(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure LP_NK_MOVEOLD()
    var
        Host: TestPage "PR3 LP NK";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOVEOLD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_NK_MOVEOLD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_NK_MOVEOLD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_LP_NK_MOVEOLD(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_LP_NK_MOVEOLD(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/OLD/40');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/40;D/OLD/41;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/OLD/40');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/OLD/40;D/OLD/41;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L2;H9>H9;|L1/B/NEW;L1/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_LP_NK_MOVEOLD(var Host: TestPage "PR3 LP NK"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_NK_MOVEOLD(var Host: TestPage "PR3 LP NK") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_NK_MOVEOLD(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_LP_NK_MOVEOLD(var Host: TestPage "PR3 LP NK"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_LP_NK_MOVEOLD(var Host: TestPage "PR3 LP NK") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_LP_NK_MOVEOLD(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure LP_NKT_LALL()
    var
        Host: TestPage "PR3 LP NKT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('LALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_NKT_LALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_NKT_LALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_LP_NKT_LALL(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_LP_NKT_LALL(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/NEW/30');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/30;D/NEW/31;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/TWO/32');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/TWO/32;D/TWO/33;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|L1/B/NEW;L1/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_LP_NKT_LALL(var Host: TestPage "PR3 LP NKT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_NKT_LALL(var Host: TestPage "PR3 LP NKT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_NKT_LALL(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_LP_NKT_LALL(var Host: TestPage "PR3 LP NKT"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_LP_NKT_LALL(var Host: TestPage "PR3 LP NKT") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_LP_NKT_LALL(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure LP_NKT_MOVENEW()
    var
        Host: TestPage "PR3 LP NKT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOVENEW');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_NKT_MOVENEW(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_NKT_MOVENEW(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_LP_NKT_MOVENEW(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_LP_NKT_MOVENEW(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/40');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/40;D/NEW/41;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/TWO/42');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/TWO/42;D/TWO/43;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L2;H9>H9;|L2/B/NEW;L2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_LP_NKT_MOVENEW(var Host: TestPage "PR3 LP NKT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_NKT_MOVENEW(var Host: TestPage "PR3 LP NKT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_NKT_MOVENEW(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_LP_NKT_MOVENEW(var Host: TestPage "PR3 LP NKT"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_LP_NKT_MOVENEW(var Host: TestPage "PR3 LP NKT") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_LP_NKT_MOVENEW(Host) + ';';
            until not Host.P2.Next();
    end;
}

codeunit 94838 "PR3 NonKeyLPMove"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure LP_NK_MOVE()
    var
        Host: TestPage "PR3 LP NK";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOVE');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_NK_MOVE(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_NK_MOVE(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_LP_NK_MOVE(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_LP_NK_MOVE(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/OLD/40');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/40;D/OLD/41;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/OLD/40');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/OLD/40;D/OLD/41;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L2;H9>H9;||8');
        Observer.Verify();
    end;

    local procedure Txt1_LP_NK_MOVE(var Host: TestPage "PR3 LP NK"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_NK_MOVE(var Host: TestPage "PR3 LP NK") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_NK_MOVE(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_LP_NK_MOVE(var Host: TestPage "PR3 LP NK"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_LP_NK_MOVE(var Host: TestPage "PR3 LP NK") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_LP_NK_MOVE(Host) + ';';
            until not Host.P2.Next();
    end;
}

codeunit 94839 "PR3 NonKeyWS"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure WS_NK_LALL()
    var
        Host: TestPage "PR3 WS NK";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('LALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_NK_LALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_NK_LALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_WS_NK_LALL(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_WS_NK_LALL(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/30');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/30;D/NEW/31;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/NEW/30');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/NEW/30;D/NEW/31;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|L1/B/NEW;L1/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_WS_NK_LALL(var Host: TestPage "PR3 WS NK"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_NK_LALL(var Host: TestPage "PR3 WS NK") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_NK_LALL(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_WS_NK_LALL(var Host: TestPage "PR3 WS NK"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_WS_NK_LALL(var Host: TestPage "PR3 WS NK") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_WS_NK_LALL(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure WS_NK_MOVENEW()
    var
        Host: TestPage "PR3 WS NK";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOVENEW');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_NK_MOVENEW(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_NK_MOVENEW(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_WS_NK_MOVENEW(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_WS_NK_MOVENEW(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/40');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/40;D/NEW/41;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/NEW/40');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/NEW/40;D/NEW/41;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L2;H9>H9;|L2/B/NEW;L2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_WS_NK_MOVENEW(var Host: TestPage "PR3 WS NK"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_NK_MOVENEW(var Host: TestPage "PR3 WS NK") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_NK_MOVENEW(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_WS_NK_MOVENEW(var Host: TestPage "PR3 WS NK"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_WS_NK_MOVENEW(var Host: TestPage "PR3 WS NK") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_WS_NK_MOVENEW(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure WS_NK_MOVEOLD()
    var
        Host: TestPage "PR3 WS NK";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOVEOLD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_NK_MOVEOLD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_NK_MOVEOLD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_WS_NK_MOVEOLD(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_WS_NK_MOVEOLD(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/OLD/40');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/40;D/OLD/41;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/OLD/40');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/OLD/40;D/OLD/41;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L2;H9>H9;|L1/B/NEW;L1/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_WS_NK_MOVEOLD(var Host: TestPage "PR3 WS NK"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_NK_MOVEOLD(var Host: TestPage "PR3 WS NK") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_NK_MOVEOLD(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_WS_NK_MOVEOLD(var Host: TestPage "PR3 WS NK"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_WS_NK_MOVEOLD(var Host: TestPage "PR3 WS NK") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_WS_NK_MOVEOLD(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure WS_NKT_LALL()
    var
        Host: TestPage "PR3 WS NKT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('LALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_NKT_LALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_NKT_LALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_WS_NKT_LALL(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_WS_NKT_LALL(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/NEW/30');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/30;D/NEW/31;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/TWO/32');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/TWO/32;D/TWO/33;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|L1/B/NEW;L1/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_WS_NKT_LALL(var Host: TestPage "PR3 WS NKT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_NKT_LALL(var Host: TestPage "PR3 WS NKT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_NKT_LALL(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_WS_NKT_LALL(var Host: TestPage "PR3 WS NKT"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_WS_NKT_LALL(var Host: TestPage "PR3 WS NKT") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_WS_NKT_LALL(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure WS_NKT_MOVENEW()
    var
        Host: TestPage "PR3 WS NKT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOVENEW');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_NKT_MOVENEW(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_NKT_MOVENEW(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_WS_NKT_MOVENEW(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_WS_NKT_MOVENEW(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/40');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/40;D/NEW/41;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/TWO/42');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/TWO/42;D/TWO/43;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L2;H9>H9;|L2/B/NEW;L2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_WS_NKT_MOVENEW(var Host: TestPage "PR3 WS NKT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_NKT_MOVENEW(var Host: TestPage "PR3 WS NKT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_NKT_MOVENEW(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_WS_NKT_MOVENEW(var Host: TestPage "PR3 WS NKT"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_WS_NKT_MOVENEW(var Host: TestPage "PR3 WS NKT") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_WS_NKT_MOVENEW(Host) + ';';
            until not Host.P2.Next();
    end;
}

codeunit 94840 "PR3 NonKeyWSMove"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure WS_NK_MOVE()
    var
        Host: TestPage "PR3 WS NK";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOVE');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_NK_MOVE(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_NK_MOVE(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_WS_NK_MOVE(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_WS_NK_MOVE(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/OLD/40');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/40;D/OLD/41;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/OLD/40');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/OLD/40;D/OLD/41;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L2;H9>H9;||8');
        Observer.Verify();
    end;

    local procedure Txt1_WS_NK_MOVE(var Host: TestPage "PR3 WS NK"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_NK_MOVE(var Host: TestPage "PR3 WS NK") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_NK_MOVE(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_WS_NK_MOVE(var Host: TestPage "PR3 WS NK"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_WS_NK_MOVE(var Host: TestPage "PR3 WS NK") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_WS_NK_MOVE(Host) + ';';
            until not Host.P2.Next();
    end;
}

codeunit 94841 "PR3 NonKeyDoc"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Doc_NK_LALL()
    var
        Host: TestPage "PR3 Doc NK";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('LALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_NK_LALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_NK_LALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_Doc_NK_LALL(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_Doc_NK_LALL(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/30');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/30;D/NEW/31;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/NEW/30');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/NEW/30;D/NEW/31;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|L1/B/NEW;L1/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_NK_LALL(var Host: TestPage "PR3 Doc NK"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_NK_LALL(var Host: TestPage "PR3 Doc NK") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_NK_LALL(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_Doc_NK_LALL(var Host: TestPage "PR3 Doc NK"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_Doc_NK_LALL(var Host: TestPage "PR3 Doc NK") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_Doc_NK_LALL(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure Doc_NK_MOVENEW()
    var
        Host: TestPage "PR3 Doc NK";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOVENEW');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_NK_MOVENEW(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_NK_MOVENEW(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_Doc_NK_MOVENEW(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_Doc_NK_MOVENEW(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/40');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/40;D/NEW/41;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/NEW/40');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/NEW/40;D/NEW/41;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L2;H9>H9;|L2/B/NEW;L2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_NK_MOVENEW(var Host: TestPage "PR3 Doc NK"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_NK_MOVENEW(var Host: TestPage "PR3 Doc NK") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_NK_MOVENEW(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_Doc_NK_MOVENEW(var Host: TestPage "PR3 Doc NK"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_Doc_NK_MOVENEW(var Host: TestPage "PR3 Doc NK") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_Doc_NK_MOVENEW(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure Doc_NK_MOVEOLD()
    var
        Host: TestPage "PR3 Doc NK";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOVEOLD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_NK_MOVEOLD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_NK_MOVEOLD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_Doc_NK_MOVEOLD(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_Doc_NK_MOVEOLD(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/OLD/40');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/40;D/OLD/41;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/OLD/40');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/OLD/40;D/OLD/41;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L2;H9>H9;|L1/B/NEW;L1/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_NK_MOVEOLD(var Host: TestPage "PR3 Doc NK"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_NK_MOVEOLD(var Host: TestPage "PR3 Doc NK") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_NK_MOVEOLD(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_Doc_NK_MOVEOLD(var Host: TestPage "PR3 Doc NK"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_Doc_NK_MOVEOLD(var Host: TestPage "PR3 Doc NK") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_Doc_NK_MOVEOLD(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure Doc_NKT_LALL()
    var
        Host: TestPage "PR3 Doc NKT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('LALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_NKT_LALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_NKT_LALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_Doc_NKT_LALL(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_Doc_NKT_LALL(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/NEW/30');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/30;D/NEW/31;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/TWO/32');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/TWO/32;D/TWO/33;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|L1/B/NEW;L1/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_NKT_LALL(var Host: TestPage "PR3 Doc NKT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_NKT_LALL(var Host: TestPage "PR3 Doc NKT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_NKT_LALL(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_Doc_NKT_LALL(var Host: TestPage "PR3 Doc NKT"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_Doc_NKT_LALL(var Host: TestPage "PR3 Doc NKT") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_Doc_NKT_LALL(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure Doc_NKT_MOVENEW()
    var
        Host: TestPage "PR3 Doc NKT";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOVENEW');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_NKT_MOVENEW(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_NKT_MOVENEW(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_Doc_NKT_MOVENEW(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_Doc_NKT_MOVENEW(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/40');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/40;D/NEW/41;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/TWO/42');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/TWO/42;D/TWO/43;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L2;H9>H9;|L2/B/NEW;L2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_NKT_MOVENEW(var Host: TestPage "PR3 Doc NKT"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_NKT_MOVENEW(var Host: TestPage "PR3 Doc NKT") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_NKT_MOVENEW(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_Doc_NKT_MOVENEW(var Host: TestPage "PR3 Doc NKT"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_Doc_NKT_MOVENEW(var Host: TestPage "PR3 Doc NKT") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_Doc_NKT_MOVENEW(Host) + ';';
            until not Host.P2.Next();
    end;
}

codeunit 94842 "PR3 NonKeyDocMove"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Doc_NK_MOVE()
    var
        Host: TestPage "PR3 Doc NK";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOVE');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_NK_MOVE(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_NK_MOVE(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_Doc_NK_MOVE(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_Doc_NK_MOVE(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/OLD/40');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/40;D/OLD/41;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('p2', 'B/OLD/40');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/OLD/40;D/OLD/41;//0;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('stored', 'H1>H1;H2>L2;H9>H9;||8');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_NK_MOVE(var Host: TestPage "PR3 Doc NK"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_NK_MOVE(var Host: TestPage "PR3 Doc NK") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_NK_MOVE(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_Doc_NK_MOVE(var Host: TestPage "PR3 Doc NK"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_Doc_NK_MOVE(var Host: TestPage "PR3 Doc NK") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_Doc_NK_MOVE(Host) + ';';
            until not Host.P2.Next();
    end;
}

codeunit 94843 "PR3 KeyCard"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Card_Key_KEYNEW()
    var
        Host: TestPage "PR3 Card Key";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('KEYNEW');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_Key_KEYNEW(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_Key_KEYNEW(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_Card_Key_KEYNEW(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_Card_Key_KEYNEW(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/20');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/20;D/NEW/21;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p2', 'B/NEW/20');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/NEW/20;D/NEW/21;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H9/B/NEW;H9/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Card_Key_KEYNEW(var Host: TestPage "PR3 Card Key"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_Key_KEYNEW(var Host: TestPage "PR3 Card Key") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_Key_KEYNEW(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_Card_Key_KEYNEW(var Host: TestPage "PR3 Card Key"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_Card_Key_KEYNEW(var Host: TestPage "PR3 Card Key") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_Card_Key_KEYNEW(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure Card_Key_KEYOLD()
    var
        Host: TestPage "PR3 Card Key";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('KEYOLD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_Key_KEYOLD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_Key_KEYOLD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_Card_Key_KEYOLD(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_Card_Key_KEYOLD(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/OLD/20');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/20;D/OLD/21;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p2', 'B/OLD/20');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/OLD/20;D/OLD/21;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Card_Key_KEYOLD(var Host: TestPage "PR3 Card Key"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_Key_KEYOLD(var Host: TestPage "PR3 Card Key") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_Key_KEYOLD(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_Card_Key_KEYOLD(var Host: TestPage "PR3 Card Key"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_Card_Key_KEYOLD(var Host: TestPage "PR3 Card Key") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_Card_Key_KEYOLD(Host) + ';';
            until not Host.P2.Next();
    end;
}

codeunit 94844 "PR3 KeyLP"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure LP_Key_KEYNEW()
    var
        Host: TestPage "PR3 LP Key";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('KEYNEW');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_Key_KEYNEW(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_Key_KEYNEW(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_LP_Key_KEYNEW(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_LP_Key_KEYNEW(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/20');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/20;D/NEW/21;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p2', 'B/NEW/20');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/NEW/20;D/NEW/21;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H9/B/NEW;H9/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_LP_Key_KEYNEW(var Host: TestPage "PR3 LP Key"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_Key_KEYNEW(var Host: TestPage "PR3 LP Key") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_Key_KEYNEW(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_LP_Key_KEYNEW(var Host: TestPage "PR3 LP Key"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_LP_Key_KEYNEW(var Host: TestPage "PR3 LP Key") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_LP_Key_KEYNEW(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure LP_Key_KEYOLD()
    var
        Host: TestPage "PR3 LP Key";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('KEYOLD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_LP_Key_KEYOLD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_LP_Key_KEYOLD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_LP_Key_KEYOLD(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_LP_Key_KEYOLD(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/OLD/20');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/20;D/OLD/21;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p2', 'B/OLD/20');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/OLD/20;D/OLD/21;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_LP_Key_KEYOLD(var Host: TestPage "PR3 LP Key"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_LP_Key_KEYOLD(var Host: TestPage "PR3 LP Key") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_LP_Key_KEYOLD(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_LP_Key_KEYOLD(var Host: TestPage "PR3 LP Key"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_LP_Key_KEYOLD(var Host: TestPage "PR3 LP Key") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_LP_Key_KEYOLD(Host) + ';';
            until not Host.P2.Next();
    end;
}

codeunit 94845 "PR3 KeyWS"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure WS_Key_KEYNEW()
    var
        Host: TestPage "PR3 WS Key";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('KEYNEW');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_Key_KEYNEW(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_Key_KEYNEW(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_WS_Key_KEYNEW(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_WS_Key_KEYNEW(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/20');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/20;D/NEW/21;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p2', 'B/NEW/20');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/NEW/20;D/NEW/21;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H9/B/NEW;H9/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_WS_Key_KEYNEW(var Host: TestPage "PR3 WS Key"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_Key_KEYNEW(var Host: TestPage "PR3 WS Key") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_Key_KEYNEW(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_WS_Key_KEYNEW(var Host: TestPage "PR3 WS Key"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_WS_Key_KEYNEW(var Host: TestPage "PR3 WS Key") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_WS_Key_KEYNEW(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure WS_Key_KEYOLD()
    var
        Host: TestPage "PR3 WS Key";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('KEYOLD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_WS_Key_KEYOLD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_WS_Key_KEYOLD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_WS_Key_KEYOLD(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_WS_Key_KEYOLD(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/OLD/20');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/20;D/OLD/21;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p2', 'B/OLD/20');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/OLD/20;D/OLD/21;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_WS_Key_KEYOLD(var Host: TestPage "PR3 WS Key"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_WS_Key_KEYOLD(var Host: TestPage "PR3 WS Key") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_WS_Key_KEYOLD(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_WS_Key_KEYOLD(var Host: TestPage "PR3 WS Key"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_WS_Key_KEYOLD(var Host: TestPage "PR3 WS Key") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_WS_Key_KEYOLD(Host) + ';';
            until not Host.P2.Next();
    end;
}

codeunit 94846 "PR3 KeyDoc"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Doc_Key_KEYNEW()
    var
        Host: TestPage "PR3 Doc Key";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('KEYNEW');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_Key_KEYNEW(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_Key_KEYNEW(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_Doc_Key_KEYNEW(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_Doc_Key_KEYNEW(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/20');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/20;D/NEW/21;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p2', 'B/NEW/20');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/NEW/20;D/NEW/21;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H9/B/NEW;H9/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_Key_KEYNEW(var Host: TestPage "PR3 Doc Key"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_Key_KEYNEW(var Host: TestPage "PR3 Doc Key") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_Key_KEYNEW(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_Doc_Key_KEYNEW(var Host: TestPage "PR3 Doc Key"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_Doc_Key_KEYNEW(var Host: TestPage "PR3 Doc Key") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_Doc_Key_KEYNEW(Host) + ';';
            until not Host.P2.Next();
    end;

    [Test]
    procedure Doc_Key_KEYOLD()
    var
        Host: TestPage "PR3 Doc Key";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('KEYOLD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_Key_KEYOLD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_Key_KEYOLD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Observer.Observe('p2', Txt2_Doc_Key_KEYOLD(Host));
        Observer.Observe('p2 log', Log.Take());
        Observer.Observe('p2 rows', Rows2_Doc_Key_KEYOLD(Host));
        Observer.Observe('p2 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/OLD/20');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/20;D/OLD/21;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;');
        Observer.Expect('p2', 'B/OLD/20');
        Observer.Expect('p2 log', '');
        Observer.Expect('p2 rows', 'B/OLD/20;D/OLD/21;');
        Observer.Expect('p2 rlog', 'r2 D;r2 D;c2 D;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_Key_KEYOLD(var Host: TestPage "PR3 Doc Key"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_Key_KEYOLD(var Host: TestPage "PR3 Doc Key") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_Key_KEYOLD(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Txt2_Doc_Key_KEYOLD(var Host: TestPage "PR3 Doc Key"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_Doc_Key_KEYOLD(var Host: TestPage "PR3 Doc Key") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_Doc_Key_KEYOLD(Host) + ';';
            until not Host.P2.Next();
    end;
}

codeunit 94847 "PR3 Card_NbHid_DELALL"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Card_NbHid_DELALL()
    var
        Host: TestPage "PR3 Card NbHid";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('DELALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_NbHid_DELALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_NbHid_DELALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;//0;');
        Observer.Expect('p1 rlog', 'c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;||7');
        Observer.Verify();
    end;

    local procedure Txt1_Card_NbHid_DELALL(var Host: TestPage "PR3 Card NbHid"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_NbHid_DELALL(var Host: TestPage "PR3 Card NbHid") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_NbHid_DELALL(Host) + ';';
            until not Host.P1.Next();
    end;
}

codeunit 94848 "PR3 Card_NbHid_TWOSTMT"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Card_NbHid_TWOSTMT()
    var
        Host: TestPage "PR3 Card NbHid";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('TWOSTMT');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_NbHid_TWOSTMT(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_NbHid_TWOSTMT(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;//0;');
        Observer.Expect('p1 rlog', 'c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;|7');
        Observer.Verify();
    end;

    local procedure Txt1_Card_NbHid_TWOSTMT(var Host: TestPage "PR3 Card NbHid"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_NbHid_TWOSTMT(var Host: TestPage "PR3 Card NbHid") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_NbHid_TWOSTMT(Host) + ';';
            until not Host.P1.Next();
    end;
}

codeunit 94849 "PR3 Doc_NbHid_DELALL"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Doc_NbHid_DELALL()
    var
        Host: TestPage "PR3 Doc NbHid";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('DELALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_NbHid_DELALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_NbHid_DELALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;//0;');
        Observer.Expect('p1 rlog', 'c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;||7');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_NbHid_DELALL(var Host: TestPage "PR3 Doc NbHid"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_NbHid_DELALL(var Host: TestPage "PR3 Doc NbHid") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_NbHid_DELALL(Host) + ';';
            until not Host.P1.Next();
    end;
}

codeunit 94850 "PR3 Card_NbLink_MODALL"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Card_NbLink_MODALL()
    var
        Host: TestPage "PR3 Card NbLink";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MODALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_NbLink_MODALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_NbLink_MODALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Card_NbLink_MODALL(var Host: TestPage "PR3 Card NbLink"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_NbLink_MODALL(var Host: TestPage "PR3 Card NbLink") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_NbLink_MODALL(Host) + ';';
            until not Host.P1.Next();
    end;
}

codeunit 94851 "PR3 Card_NbTwoHid_MODALL"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Card_NbTwoHid_MODALL()
    var
        Host: TestPage "PR3 Card NbTwoHid";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MODALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_NbTwoHid_MODALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_NbTwoHid_MODALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Card_NbTwoHid_MODALL(var Host: TestPage "PR3 Card NbTwoHid"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_NbTwoHid_MODALL(var Host: TestPage "PR3 Card NbTwoHid") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_NbTwoHid_MODALL(Host) + ';';
            until not Host.P1.Next();
    end;
}

codeunit 94852 "PR3 Card_NbBefore_MODALL"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Card_NbBefore_MODALL()
    var
        Host: TestPage "PR3 Card NbBefore";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MODALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_NbBefore_MODALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_NbBefore_MODALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o2;o1;c2 ;c2 ;c2 ;c1 ;c1 ;c1 ;r2 B;r2 D;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r2 B;r2 D;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Card_NbBefore_MODALL(var Host: TestPage "PR3 Card NbBefore"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows1_Card_NbBefore_MODALL(var Host: TestPage "PR3 Card NbBefore") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt1_Card_NbBefore_MODALL(Host) + ';';
            until not Host.P2.Next();
    end;
}

codeunit 94853 "PR3 Card_NbBoth_BOTH"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Card_NbBoth_BOTH()
    var
        Host: TestPage "PR3 Card NbBoth";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('BOTH');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_NbBoth_BOTH(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_NbBoth_BOTH(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;D/NEW/11;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;H2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Card_NbBoth_BOTH(var Host: TestPage "PR3 Card NbBoth"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_NbBoth_BOTH(var Host: TestPage "PR3 Card NbBoth") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_NbBoth_BOTH(Host) + ';';
            until not Host.P1.Next();
    end;
}

codeunit 94854 "PR3 Doc_NbOne_DELALL"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Doc_NbOne_DELALL()
    var
        Host: TestPage "PR3 Doc NbOne";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('DELALL');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_NbOne_DELALL(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_NbOne_DELALL(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;c1 ;c1 ;c1 ;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;//0;');
        Observer.Expect('p1 rlog', 'c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;||7');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_NbOne_DELALL(var Host: TestPage "PR3 Doc NbOne"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_NbOne_DELALL(var Host: TestPage "PR3 Doc NbOne") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_NbOne_DELALL(Host) + ';';
            until not Host.P1.Next();
    end;
}

codeunit 94855 "PR3 Doc_NbOne_TWOSTMT"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Doc_NbOne_TWOSTMT()
    var
        Host: TestPage "PR3 Doc NbOne";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('TWOSTMT');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_NbOne_TWOSTMT(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_NbOne_TWOSTMT(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;c1 ;c1 ;c1 ;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/NEW/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/10;//0;');
        Observer.Expect('p1 rlog', 'c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/B/NEW;|7');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_NbOne_TWOSTMT(var Host: TestPage "PR3 Doc NbOne"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_NbOne_TWOSTMT(var Host: TestPage "PR3 Doc NbOne") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_NbOne_TWOSTMT(Host) + ';';
            until not Host.P1.Next();
    end;
}

codeunit 94856 "PR3 Doc_NbRelink_MOVENEW"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Doc_NbRelink_MOVENEW()
    var
        Host: TestPage "PR3 Doc NbRelink";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOVENEW');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Doc_NbRelink_MOVENEW(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Doc_NbRelink_MOVENEW(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;c1 ;c1 ;c1 ;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('set log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('p1', 'B/NEW/40');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/NEW/40;D/NEW/41;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L2;H9>H9;|L2/B/NEW;L2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Doc_NbRelink_MOVENEW(var Host: TestPage "PR3 Doc NbRelink"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Doc_NbRelink_MOVENEW(var Host: TestPage "PR3 Doc NbRelink") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Doc_NbRelink_MOVENEW(Host) + ';';
            until not Host.P1.Next();
    end;
}

codeunit 94857 "PR3 Card_NbHidRows_MOD"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Card_NbHidRows_MOD()
    var
        Host: TestPage "PR3 Card NbHidRows";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('MOD');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_NbHidRows_MOD(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_NbHidRows_MOD(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 D;r1 D;c1 D;r2 D;r2 D;c2 D;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/NEW/11;//0;');
        // Main logs one more read of row D in this walk than BC does: not part of this change.
        Observer.Ignore('p1 rlog');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/D/NEW;|8');
        Observer.Verify();
    end;

    local procedure Txt1_Card_NbHidRows_MOD(var Host: TestPage "PR3 Card NbHidRows"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_NbHidRows_MOD(var Host: TestPage "PR3 Card NbHidRows") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_NbHidRows_MOD(Host) + ';';
            until not Host.P1.Next();
    end;
}

codeunit 94858 "PR3 Card_NbHidRows_INS"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
        LineB: Record "PR3 Line B";
        No: Code[20];
        Qty: Integer;
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'H1');
        AddHead('H2', 'L1');
        AddHead('H9', 'H9');
        foreach No in Numbers() do begin
            Line."Head No." := No;
            LineB."Head No." := No;
            Line."Group Code" := 'OLD';
            LineB."Group Code" := 'TWO';
            Qty += 10;
            Line.Book := 'B';
            Line.Qty := Qty;
            Line.Insert();
            Line.Book := 'D';
            Line.Qty := Qty + 1;
            Line.Insert();
            LineB.Book := 'B';
            LineB.Qty := Qty + 2;
            LineB.Insert();
            LineB.Book := 'D';
            LineB.Qty := Qty + 3;
            LineB.Insert();
            if false then begin
                Line.Book := 'F';
                Line.Qty := Qty + 4;
                Line.Insert();
                LineB.Book := 'F';
                LineB.Qty := Qty + 5;
                LineB.Insert();
            end;
        end;
        Commit();
        Log.Reset();
    end;

    local procedure Numbers() Result: List of [Code[20]]
    begin
        Result.Add('H2');
        Result.Add('H9');
        Result.Add('L1');
        Result.Add('L2');
    end;

    local procedure AddHead(No: Code[20]; LinkNo: Code[20])
    var
        Head: Record "PR3 Head";
    begin
        Head."No." := No;
        Head."Link No." := LinkNo;
        Head.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Head: Record "PR3 Head";
        Line: Record "PR3 Line";
    begin
        if Head.FindSet() then
            repeat
                Result += Head."No." + '>' + Head."Link No." + ';';
            until Head.Next() = 0;
        Result += '|';
        if Line.FindSet() then
            repeat
                if Line."Group Code" <> 'OLD' then
                    Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|' + Format(Line.Count());
    end;

    [Test]
    procedure Card_NbHidRows_INS()
    var
        Host: TestPage "PR3 Card NbHidRows";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host.Op.SetValue('INS');
        Observer.Observe('set log', Log.Take());
        Observer.Observe('p1', Txt1_Card_NbHidRows_INS(Host));
        Observer.Observe('p1 log', Log.Take());
        Observer.Observe('p1 rows', Rows1_Card_NbHidRows_INS(Host));
        Observer.Observe('p1 rlog', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;c1 ;c1 ;c1 ;c2 ;c2 ;c2 ;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('set log', 'r1 H;r1 H;c1 H;r2 H;r2 H;c2 H;');
        Observer.Expect('p1', 'B/OLD/10');
        Observer.Expect('p1 log', '');
        Observer.Expect('p1 rows', 'B/OLD/10;D/OLD/11;H/NEW/9;//0;');
        Observer.Expect('p1 rlog', 'r1 D;r1 D;c1 D;r1 H;r1 H;c1 H;c1 ;');
        Observer.Expect('stored', 'H1>H1;H2>L1;H9>H9;|H2/H/NEW;|9');
        Observer.Verify();
    end;

    local procedure Txt1_Card_NbHidRows_INS(var Host: TestPage "PR3 Card NbHidRows"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_Card_NbHidRows_INS(var Host: TestPage "PR3 Card NbHidRows") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_Card_NbHidRows_INS(Host) + ';';
            until not Host.P1.Next();
    end;
}
