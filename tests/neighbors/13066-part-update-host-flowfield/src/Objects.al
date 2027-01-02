table 50100 "NB Box"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; "Sum"; Integer) { FieldClass = FlowField; CalcFormula = sum("NB Stock".Qty where("Box No." = field("No."))); }
        field(3; Dec; Decimal) { FieldClass = FlowField; CalcFormula = sum("NB Stock".Amt where("Box No." = field("No."))); }
        field(4; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("NB Stock" where("Box No." = field("No."))); }
        field(5; Neg; Integer) { FieldClass = FlowField; CalcFormula = -sum("NB Stock".Qty where("Box No." = field("No."))); }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50101 "NB Stock"
{
    fields
    {
        field(1; "Box No."; Code[10]) { }
        field(2; Line; Integer) { }
        field(3; Qty; Integer) { }
        field(4; Amt; Decimal) { }
    }
    keys { key(PK; "Box No.", Line) { Clustered = true; } }
}

table 50102 "NB Row"
{
    fields
    {
        field(1; "Box No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Grp; Code[10]) { }
        field(4; Qty; Integer) { }
    }
    keys { key(PK; "Box No.", "Line No.") { Clustered = true; } }
}

codeunit 50100 "NB Log"
{
    SingleInstance = true;

    var
        T: Text;

    procedure Add(L: Text)
    begin
        T += L + ';';
    end;

    procedure Take() R: Text
    begin
        R := T;
        T := '';
    end;
}

page 50111 "NB Part"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Grp; Rec.Grp) { }
                field(Qty; Rec.Qty)
                {
                    trigger OnValidate()
                    var
                        Stock: Record "NB Stock";
                    begin
                        Log.Add('validate ' + Rec.Grp);
                        
                        CurrPage.Update();
                    end;
                }
            }
        }
    }

    procedure Fill()
    begin
        Log.Add('Fill');
        Rec.Reset();
        Rec.DeleteAll(false);
        AddRow(10000, 'A', 4);
        AddRow(20000, 'B', 6);
        if Rec.FindSet() then;
    end;

    local procedure AddRow(LineNo: Integer; Grp: Code[10]; Qty: Integer)
    begin
        Rec.Init();
        Rec."Box No." := 'H';
        Rec."Line No." := LineNo;
        Rec.Grp := Grp;
        Rec.Qty := Qty;
        Rec.Insert(false);
    end;

    var
        Log: Codeunit "NB Log";
}

page 50112 "NB Part F"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Grp; Rec.Grp) { }
                field(Qty; Rec.Qty)
                {
                    trigger OnValidate()
                    var
                        Stock: Record "NB Stock";
                    begin
                        Log.Add('validate ' + Rec.Grp);
                        
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }

    procedure Fill()
    begin
        Log.Add('Fill');
        Rec.Reset();
        Rec.DeleteAll(false);
        AddRow(10000, 'A', 4);
        AddRow(20000, 'B', 6);
        if Rec.FindSet() then;
    end;

    local procedure AddRow(LineNo: Integer; Grp: Code[10]; Qty: Integer)
    begin
        Rec.Init();
        Rec."Box No." := 'H';
        Rec."Line No." := LineNo;
        Rec.Grp := Grp;
        Rec.Qty := Qty;
        Rec.Insert(false);
    end;

    var
        Log: Codeunit "NB Log";
}

page 50113 "NB Part S"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Grp; Rec.Grp) { }
                field(Qty; Rec.Qty)
                {
                    trigger OnValidate()
                    var
                        Stock: Record "NB Stock";
                    begin
                        Log.Add('validate ' + Rec.Grp);
                        
                        CurrPage.Update();
                    end;
                }
            }
        }
    }

    procedure Fill()
    begin
        Log.Add('Fill');
        Rec.Reset();
        Rec.DeleteAll(false);
        AddRow(10000, 'A', 4);
        AddRow(20000, 'B', 6);
        if Rec.FindSet() then;
    end;

    local procedure AddRow(LineNo: Integer; Grp: Code[10]; Qty: Integer)
    begin
        Rec.Init();
        Rec."Box No." := 'H';
        Rec."Line No." := LineNo;
        Rec.Grp := Grp;
        Rec.Qty := Qty;
        Rec.Insert(false);
    end;

    var
        Log: Codeunit "NB Log";
}

page 50114 "NB Part G"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Grp; Rec.Grp) { }
                field(Qty; Rec.Qty)
                {
                    trigger OnValidate()
                    var
                        Stock: Record "NB Stock";
                    begin
                        Log.Add('validate ' + Rec.Grp);
                        
                        CurrPage.Update();
                    end;
                }
            }
        }
    }

    procedure Fill()
    begin
        Log.Add('Fill');
        Rec.Reset();
        Rec.DeleteAll(false);
        AddRow(10000, 'A', 4);
        AddRow(20000, 'B', 6);
        if Rec.FindSet() then;
    end;

    local procedure AddRow(LineNo: Integer; Grp: Code[10]; Qty: Integer)
    begin
        Rec.Init();
        Rec."Box No." := 'H';
        Rec."Line No." := LineNo;
        Rec.Grp := Grp;
        Rec.Qty := Qty;
        Rec.Insert(false);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('part get ' + Rec.Grp);
    end;

    var
        Log: Codeunit "NB Log";
}

page 50115 "NB Part W"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Grp; Rec.Grp) { }
                field(Qty; Rec.Qty)
                {
                    trigger OnValidate()
                    var
                        Stock: Record "NB Stock";
                    begin
                        Log.Add('validate ' + Rec.Grp);
                        if Stock.Get('H', 1) then begin Stock.Qty += 2; Stock.Modify(); end else begin Stock."Box No." := 'H'; Stock.Line := 1; Stock.Qty := 2; Stock.Insert(); end;
                        CurrPage.Update();
                    end;
                }
            }
        }
    }

    procedure Fill()
    begin
        Log.Add('Fill');
        Rec.Reset();
        Rec.DeleteAll(false);
        AddRow(10000, 'A', 4);
        AddRow(20000, 'B', 6);
        if Rec.FindSet() then;
    end;

    local procedure AddRow(LineNo: Integer; Grp: Code[10]; Qty: Integer)
    begin
        Rec.Init();
        Rec."Box No." := 'H';
        Rec."Line No." := LineNo;
        Rec.Grp := Grp;
        Rec.Qty := Qty;
        Rec.Insert(false);
    end;

    var
        Log: Codeunit "NB Log";
}

page 50116 "NB Host Served"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Sum") { }
            }
            part(Lines; "NB Part")
            {
                SubPageLink = "Box No." = field("No.");
                
            }
            
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

page 50117 "NB Host Zero"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Sum") { }
            }
            part(Lines; "NB Part")
            {
                SubPageLink = "Box No." = field("No.");
                
            }
            
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

page 50118 "NB Host Decimal"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Dec") { }
            }
            part(Lines; "NB Part")
            {
                SubPageLink = "Box No." = field("No.");
                
            }
            
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

page 50119 "NB Host Count"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Cnt") { }
            }
            part(Lines; "NB Part")
            {
                SubPageLink = "Box No." = field("No.");
                
            }
            
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

page 50120 "NB Host Negated"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Neg") { }
            }
            part(Lines; "NB Part")
            {
                SubPageLink = "Box No." = field("No.");
                
            }
            
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

page 50121 "NB Host Document"
{
    PageType = Document;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Sum") { }
            }
            part(Lines; "NB Part")
            {
                SubPageLink = "Box No." = field("No.");
                
            }
            
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

page 50122 "NB Host ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Sum") { }
            }
            part(Lines; "NB Part")
            {
                SubPageLink = "Box No." = field("No.");
                
            }
            
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

page 50123 "NB Host NoLink"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Sum") { }
            }
            part(Lines; "NB Part")
            {
                
                
            }
            
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

page 50124 "NB Host SubPart"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Sum") { }
            }
            part(Lines; "NB Part")
            {
                SubPageLink = "Box No." = field("No.");
                UpdatePropagation = SubPart;
            }
            
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

page 50125 "NB Host Both"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Sum") { }
            }
            part(Lines; "NB Part")
            {
                SubPageLink = "Box No." = field("No.");
                UpdatePropagation = Both;
            }
            
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

page 50126 "NB Host TwoParts"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Sum") { }
            }
            part(Lines; "NB Part")
            {
                SubPageLink = "Box No." = field("No.");
                
            }
            part(Other; "NB Part") { SubPageLink = "Box No." = field("No."); }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

page 50127 "NB Host HostCurrRec"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Sum") { }
            }
            part(Lines; "NB Part")
            {
                SubPageLink = "Box No." = field("No.");
                
            }
            
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host curr');
    end;

}

page 50128 "NB Host UpdateFalse"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Sum") { }
            }
            part(Lines; "NB Part F")
            {
                SubPageLink = "Box No." = field("No.");
                
            }
            
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

page 50129 "NB Host StoredPart"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Sum") { }
            }
            part(Lines; "NB Part S")
            {
                SubPageLink = "Box No." = field("No.");
                
            }
            
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

page 50130 "NB Host PartTrigger"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Sum") { }
            }
            part(Lines; "NB Part G")
            {
                SubPageLink = "Box No." = field("No.");
                
            }
            
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

page 50131 "NB Host ValueMoved"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Sum") { }
            }
            part(Lines; "NB Part W")
            {
                SubPageLink = "Box No." = field("No.");
                
            }
            
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

page 50132 "NB Host Extended"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Sum") { }
            }
            part(Lines; "NB Part")
            {
                SubPageLink = "Box No." = field("No.");
                
            }
            
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

pageextension 50150 "NB Ext" extends "NB Host Extended"
{
}

page 50160 "NB Host Hidden"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Sum") { }
            }
            part(Lines; "NB Part")
            {
                SubPageLink = "Box No." = field("No.");
                
            }
            
            part(Other; "NB Part") { SubPageLink = "Box No." = field("No."); Visible = false; }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

page 50161 "NB Host OnOpen"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Sum") { }
            }
            part(Lines; "NB Part")
            {
                SubPageLink = "Box No." = field("No.");
                
            }
            
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}

page 50170 "NB Part N"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    InsertAllowed = true;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Grp; Rec.Grp) { }
                field(Qty; Rec.Qty)
                {
                    trigger OnValidate()
                    var
                        Stock: Record "NB Stock";
                    begin
                        Log.Add('validate ' + Rec.Grp);
                        
                        CurrPage.Update();
                    end;
                }
            }
        }
    }

    procedure Fill()
    begin
        Log.Add('Fill');
        Rec.Reset();
        Rec.DeleteAll(false);
        AddRow(10000, 'A', 4);
        AddRow(20000, 'B', 6);
        if Rec.FindSet() then;
    end;

    local procedure AddRow(LineNo: Integer; Grp: Code[10]; Qty: Integer)
    begin
        Rec.Init();
        Rec."Box No." := 'H';
        Rec."Line No." := LineNo;
        Rec.Grp := Grp;
        Rec.Qty := Qty;
        Rec.Insert(false);
    end;

    var
        Log: Codeunit "NB Log";
}

page 50171 "NB Host NewRow"
{
    PageType = Card;
    SourceTable = "NB Box";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Total; Rec."Sum") { }
            }
            part(Lines; "NB Part N")
            {
                SubPageLink = "Box No." = field("No.");
                
            }
            
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('host');
        CurrPage.Lines.Page.Fill();
    end;

}
