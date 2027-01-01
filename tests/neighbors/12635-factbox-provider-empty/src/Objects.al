// Variants of the corpus objects of al-runner issue 12635, each one fact beside the served shape.
table 68170 "FPE Host"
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

table 68171 "FPE Row"
{
    fields
    {
        field(1; "Line No."; Integer) { }
    }
    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

table 68172 "FPE Stored Row"
{
    fields
    {
        field(1; "Line No."; Integer) { }
    }
    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

codeunit 68170 "FPE Log"
{
    SingleInstance = true;

    var
        Trace: Text;

    procedure Add(Entry: Text)
    begin
        Trace += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Trace;
        Trace := '';
    end;
}

page 68250 "FPE Find Lines"
{
    PageType = ListPart;
    SourceTable = "FPE Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ApplicationArea = All;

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

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        if not Hidden then
            Found := Rec.Find(Which);
        Log.Add('L.find(' + Which + ')=' + Format(Found, 0, 9) + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('L.next(' + Format(Steps) + ')=' + Format(Moved));
        exit(Moved);
    end;

    procedure Fill()
    begin
        if not Rec.IsEmpty() then
            exit;
        Rec."Line No." := 10000;
        Rec.Insert();
    end;

    procedure Hide(Value: Boolean)
    begin
        Hidden := Value;
    end;

    procedure More()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
        Rec."Line No." := 30000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure OneMore()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure Fourth()
    begin
        Rec."Line No." := 40000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure Unfilter()
    begin
        Rec.SetRange("Line No.");
    end;

    procedure InsertSecond()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
    end;

    procedure Refill()
    begin
        Rec."Line No." := 10000;
        Rec.Insert();
    end;

    procedure FilterOut()
    begin
        Rec.SetRange("Line No.", 1);
    end;

    procedure Empty()
    begin
        Rec.DeleteAll();
    end;

    var
        Log: Codeunit "FPE Log";
        Hidden: Boolean;
}

page 68254 "FPE Find Box"
{
    PageType = CardPart;
    SourceTable = "FPE Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Details)
            {
                Visible = HasLine;
                field(Shown; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        LineNo: Integer;
    begin
        Log.Add('B.find(' + Which + '):' + State());
        Rec.FilterGroup(4);
        if Rec.GetFilter("Line No.") <> '' then
            LineNo := Rec.GetRangeMin("Line No.");
        Rec.FilterGroup(0);
        if not Rec.Get(LineNo) then begin
            Rec."Line No." := LineNo;
            Rec.Insert();
        end;
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('B.row:' + State());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        HasLine := Rec."Line No." <> 0;
        Log.Add('B.curr:' + State());
    end;

    local procedure State() Result: Text
    var
        Group: Integer;
    begin
        Group := Rec.FilterGroup();
        Rec.FilterGroup(4);
        Result := Format(Rec."Line No.") + '[' + Rec.GetFilter("Line No.") + ']';
        Rec.FilterGroup(Group);
    end;

    var
        Log: Codeunit "FPE Log";
        HasLine: Boolean;
}

page 68256 "FPE Card"
{
    PageType = Card;
    SourceTable = "FPE Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HideUpdFalse; HideUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(HideUpdTrue; HideUpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(HideOnly; HideOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                    end;
                }
                field(ShowUpdFalse; ShowUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(ShowOnly; ShowOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                    end;
                }
                field(MoreRows; MoreRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                    end;
                }
                field(TwoRows; TwoRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(FourRows; FourRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                        CurrPage.Lines.Page.Fourth();
                    end;
                }
                field(UpdFalse; UpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UpdTrue; UpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(FilterUpdFalse; FilterUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.FilterOut();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(DeleteUpdFalse; DeleteUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Empty();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UnfilterOnly; UnfilterOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Unfilter();
                    end;
                }
                field(RefillOnly; RefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                    end;
                }
                field(RefillTwoOnly; RefillTwoOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(RefillTwoStayOnly; RefillTwoStayOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.InsertSecond();
                    end;
                }
                field(HideRefillOnly; HideRefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Refill();
                    end;
                }
            }
            part(Lines; "FPE Find Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Details; "FPE Find Box")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Fill();
    end;

    var
        HideUpdFalse: Boolean;
        HideUpdTrue: Boolean;
        HideOnly: Boolean;
        ShowUpdFalse: Boolean;
        ShowOnly: Boolean;
        MoreRows: Boolean;
        TwoRows: Boolean;
        FourRows: Boolean;
        UpdFalse: Boolean;
        UpdTrue: Boolean;
        FilterUpdFalse: Boolean;
        DeleteUpdFalse: Boolean;
        UnfilterOnly: Boolean;
        RefillOnly: Boolean;
        RefillTwoOnly: Boolean;
        RefillTwoStayOnly: Boolean;
        HideRefillOnly: Boolean;
}

page 68251 "FPE Plain Lines"
{
    PageType = ListPart;
    SourceTable = "FPE Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ApplicationArea = All;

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

    procedure Fill()
    begin
        if not Rec.IsEmpty() then
            exit;
        Rec."Line No." := 10000;
        Rec.Insert();
    end;

    procedure More()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
        Rec."Line No." := 30000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure OneMore()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure Fourth()
    begin
        Rec."Line No." := 40000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure Unfilter()
    begin
        Rec.SetRange("Line No.");
    end;

    procedure InsertSecond()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
    end;

    procedure Refill()
    begin
        Rec."Line No." := 10000;
        Rec.Insert();
    end;

    procedure FilterOut()
    begin
        Rec.SetRange("Line No.", 1);
    end;

    procedure Empty()
    begin
        Rec.DeleteAll();
    end;

    var
        Log: Codeunit "FPE Log";
}

page 68259 "FPE Plain Card"
{
    PageType = Card;
    SourceTable = "FPE Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(UpdFalse; UpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UpdTrue; UpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(FilterUpdFalse; FilterUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.FilterOut();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(DeleteUpdFalse; DeleteUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Empty();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UnfilterOnly; UnfilterOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Unfilter();
                    end;
                }
                field(RefillOnly; RefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                    end;
                }
                field(RefillTwoOnly; RefillTwoOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(RefillTwoStayOnly; RefillTwoStayOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.InsertSecond();
                    end;
                }
            }
            part(Lines; "FPE Plain Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Details; "FPE Find Box")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Fill();
    end;

    var
        UpdFalse: Boolean;
        UpdTrue: Boolean;
        FilterUpdFalse: Boolean;
        DeleteUpdFalse: Boolean;
        UnfilterOnly: Boolean;
        RefillOnly: Boolean;
        RefillTwoOnly: Boolean;
        RefillTwoStayOnly: Boolean;
}

page 50101 "N ListPlus"
{
    PageType = ListPlus;
    SourceTable = "FPE Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HideUpdFalse; HideUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(HideUpdTrue; HideUpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(HideOnly; HideOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                    end;
                }
                field(ShowUpdFalse; ShowUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(ShowOnly; ShowOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                    end;
                }
                field(MoreRows; MoreRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                    end;
                }
                field(TwoRows; TwoRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(FourRows; FourRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                        CurrPage.Lines.Page.Fourth();
                    end;
                }
                field(UpdFalse; UpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UpdTrue; UpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(FilterUpdFalse; FilterUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.FilterOut();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(DeleteUpdFalse; DeleteUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Empty();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UnfilterOnly; UnfilterOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Unfilter();
                    end;
                }
                field(RefillOnly; RefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                    end;
                }
                field(RefillTwoOnly; RefillTwoOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(RefillTwoStayOnly; RefillTwoStayOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.InsertSecond();
                    end;
                }
                field(HideRefillOnly; HideRefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Refill();
                    end;
                }
            }
            part(Lines; "FPE Find Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Details; "FPE Find Box")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Fill();
    end;

    var
        HideUpdFalse: Boolean;
        HideUpdTrue: Boolean;
        HideOnly: Boolean;
        ShowUpdFalse: Boolean;
        ShowOnly: Boolean;
        MoreRows: Boolean;
        TwoRows: Boolean;
        FourRows: Boolean;
        UpdFalse: Boolean;
        UpdTrue: Boolean;
        FilterUpdFalse: Boolean;
        DeleteUpdFalse: Boolean;
        UnfilterOnly: Boolean;
        RefillOnly: Boolean;
        RefillTwoOnly: Boolean;
        RefillTwoStayOnly: Boolean;
        HideRefillOnly: Boolean;
}

page 50102 "N Lines Insert"
{
    PageType = ListPart;
    SourceTable = "FPE Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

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

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        if not Hidden then
            Found := Rec.Find(Which);
        Log.Add('L.find(' + Which + ')=' + Format(Found, 0, 9) + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('L.next(' + Format(Steps) + ')=' + Format(Moved));
        exit(Moved);
    end;

    procedure Fill()
    begin
        if not Rec.IsEmpty() then
            exit;
        Rec."Line No." := 10000;
        Rec.Insert();
    end;

    procedure Hide(Value: Boolean)
    begin
        Hidden := Value;
    end;

    procedure More()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
        Rec."Line No." := 30000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure OneMore()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure Fourth()
    begin
        Rec."Line No." := 40000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure Unfilter()
    begin
        Rec.SetRange("Line No.");
    end;

    procedure InsertSecond()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
    end;

    procedure Refill()
    begin
        Rec."Line No." := 10000;
        Rec.Insert();
    end;

    procedure FilterOut()
    begin
        Rec.SetRange("Line No.", 1);
    end;

    procedure Empty()
    begin
        Rec.DeleteAll();
    end;

    var
        Log: Codeunit "FPE Log";
        Hidden: Boolean;
}

page 50103 "N Card Insert"
{
    PageType = Card;
    SourceTable = "FPE Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HideUpdFalse; HideUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(HideUpdTrue; HideUpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(HideOnly; HideOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                    end;
                }
                field(ShowUpdFalse; ShowUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(ShowOnly; ShowOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                    end;
                }
                field(MoreRows; MoreRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                    end;
                }
                field(TwoRows; TwoRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(FourRows; FourRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                        CurrPage.Lines.Page.Fourth();
                    end;
                }
                field(UpdFalse; UpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UpdTrue; UpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(FilterUpdFalse; FilterUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.FilterOut();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(DeleteUpdFalse; DeleteUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Empty();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UnfilterOnly; UnfilterOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Unfilter();
                    end;
                }
                field(RefillOnly; RefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                    end;
                }
                field(RefillTwoOnly; RefillTwoOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(RefillTwoStayOnly; RefillTwoStayOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.InsertSecond();
                    end;
                }
                field(HideRefillOnly; HideRefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Refill();
                    end;
                }
            }
            part(Lines; "N Lines Insert") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Details; "FPE Find Box")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Fill();
    end;

    var
        HideUpdFalse: Boolean;
        HideUpdTrue: Boolean;
        HideOnly: Boolean;
        ShowUpdFalse: Boolean;
        ShowOnly: Boolean;
        MoreRows: Boolean;
        TwoRows: Boolean;
        FourRows: Boolean;
        UpdFalse: Boolean;
        UpdTrue: Boolean;
        FilterUpdFalse: Boolean;
        DeleteUpdFalse: Boolean;
        UnfilterOnly: Boolean;
        RefillOnly: Boolean;
        RefillTwoOnly: Boolean;
        RefillTwoStayOnly: Boolean;
        HideRefillOnly: Boolean;
}

page 50104 "N Lines ReadOnly"
{
    PageType = ListPart;
    SourceTable = "FPE Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    Editable = false;
    ApplicationArea = All;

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

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        if not Hidden then
            Found := Rec.Find(Which);
        Log.Add('L.find(' + Which + ')=' + Format(Found, 0, 9) + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('L.next(' + Format(Steps) + ')=' + Format(Moved));
        exit(Moved);
    end;

    procedure Fill()
    begin
        if not Rec.IsEmpty() then
            exit;
        Rec."Line No." := 10000;
        Rec.Insert();
    end;

    procedure Hide(Value: Boolean)
    begin
        Hidden := Value;
    end;

    procedure More()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
        Rec."Line No." := 30000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure OneMore()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure Fourth()
    begin
        Rec."Line No." := 40000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure Unfilter()
    begin
        Rec.SetRange("Line No.");
    end;

    procedure InsertSecond()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
    end;

    procedure Refill()
    begin
        Rec."Line No." := 10000;
        Rec.Insert();
    end;

    procedure FilterOut()
    begin
        Rec.SetRange("Line No.", 1);
    end;

    procedure Empty()
    begin
        Rec.DeleteAll();
    end;

    var
        Log: Codeunit "FPE Log";
        Hidden: Boolean;
}

page 50105 "N Card ReadOnly"
{
    PageType = Card;
    SourceTable = "FPE Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HideUpdFalse; HideUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(HideUpdTrue; HideUpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(HideOnly; HideOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                    end;
                }
                field(ShowUpdFalse; ShowUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(ShowOnly; ShowOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                    end;
                }
                field(MoreRows; MoreRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                    end;
                }
                field(TwoRows; TwoRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(FourRows; FourRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                        CurrPage.Lines.Page.Fourth();
                    end;
                }
                field(UpdFalse; UpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UpdTrue; UpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(FilterUpdFalse; FilterUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.FilterOut();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(DeleteUpdFalse; DeleteUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Empty();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UnfilterOnly; UnfilterOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Unfilter();
                    end;
                }
                field(RefillOnly; RefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                    end;
                }
                field(RefillTwoOnly; RefillTwoOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(RefillTwoStayOnly; RefillTwoStayOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.InsertSecond();
                    end;
                }
                field(HideRefillOnly; HideRefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Refill();
                    end;
                }
            }
            part(Lines; "N Lines ReadOnly") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Details; "FPE Find Box")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Fill();
    end;

    var
        HideUpdFalse: Boolean;
        HideUpdTrue: Boolean;
        HideOnly: Boolean;
        ShowUpdFalse: Boolean;
        ShowOnly: Boolean;
        MoreRows: Boolean;
        TwoRows: Boolean;
        FourRows: Boolean;
        UpdFalse: Boolean;
        UpdTrue: Boolean;
        FilterUpdFalse: Boolean;
        DeleteUpdFalse: Boolean;
        UnfilterOnly: Boolean;
        RefillOnly: Boolean;
        RefillTwoOnly: Boolean;
        RefillTwoStayOnly: Boolean;
        HideRefillOnly: Boolean;
}

page 50106 "N Lines Row"
{
    PageType = ListPart;
    SourceTable = "FPE Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ApplicationArea = All;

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

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        if not Hidden then
            Found := Rec.Find(Which);
        Log.Add('L.find(' + Which + ')=' + Format(Found, 0, 9) + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('L.next(' + Format(Steps) + ')=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('L.row');
    end;

    procedure Fill()
    begin
        if not Rec.IsEmpty() then
            exit;
        Rec."Line No." := 10000;
        Rec.Insert();
    end;

    procedure Hide(Value: Boolean)
    begin
        Hidden := Value;
    end;

    procedure More()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
        Rec."Line No." := 30000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure OneMore()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure Fourth()
    begin
        Rec."Line No." := 40000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure Unfilter()
    begin
        Rec.SetRange("Line No.");
    end;

    procedure InsertSecond()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
    end;

    procedure Refill()
    begin
        Rec."Line No." := 10000;
        Rec.Insert();
    end;

    procedure FilterOut()
    begin
        Rec.SetRange("Line No.", 1);
    end;

    procedure Empty()
    begin
        Rec.DeleteAll();
    end;

    var
        Log: Codeunit "FPE Log";
        Hidden: Boolean;
}

page 50107 "N Card Row"
{
    PageType = Card;
    SourceTable = "FPE Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HideUpdFalse; HideUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(HideUpdTrue; HideUpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(HideOnly; HideOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                    end;
                }
                field(ShowUpdFalse; ShowUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(ShowOnly; ShowOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                    end;
                }
                field(MoreRows; MoreRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                    end;
                }
                field(TwoRows; TwoRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(FourRows; FourRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                        CurrPage.Lines.Page.Fourth();
                    end;
                }
                field(UpdFalse; UpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UpdTrue; UpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(FilterUpdFalse; FilterUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.FilterOut();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(DeleteUpdFalse; DeleteUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Empty();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UnfilterOnly; UnfilterOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Unfilter();
                    end;
                }
                field(RefillOnly; RefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                    end;
                }
                field(RefillTwoOnly; RefillTwoOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(RefillTwoStayOnly; RefillTwoStayOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.InsertSecond();
                    end;
                }
                field(HideRefillOnly; HideRefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Refill();
                    end;
                }
            }
            part(Lines; "N Lines Row") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Details; "FPE Find Box")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Fill();
    end;

    var
        HideUpdFalse: Boolean;
        HideUpdTrue: Boolean;
        HideOnly: Boolean;
        ShowUpdFalse: Boolean;
        ShowOnly: Boolean;
        MoreRows: Boolean;
        TwoRows: Boolean;
        FourRows: Boolean;
        UpdFalse: Boolean;
        UpdTrue: Boolean;
        FilterUpdFalse: Boolean;
        DeleteUpdFalse: Boolean;
        UnfilterOnly: Boolean;
        RefillOnly: Boolean;
        RefillTwoOnly: Boolean;
        RefillTwoStayOnly: Boolean;
        HideRefillOnly: Boolean;
}

page 50108 "N Lines FindOnly"
{
    PageType = ListPart;
    SourceTable = "FPE Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ApplicationArea = All;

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

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        if not Hidden then
            Found := Rec.Find(Which);
        Log.Add('L.find(' + Which + ')=' + Format(Found, 0, 9) + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    local procedure OnNext(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('L.next(' + Format(Steps) + ')=' + Format(Moved));
        exit(Moved);
    end;

    procedure Fill()
    begin
        if not Rec.IsEmpty() then
            exit;
        Rec."Line No." := 10000;
        Rec.Insert();
    end;

    procedure Hide(Value: Boolean)
    begin
        Hidden := Value;
    end;

    procedure More()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
        Rec."Line No." := 30000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure OneMore()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure Fourth()
    begin
        Rec."Line No." := 40000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure Unfilter()
    begin
        Rec.SetRange("Line No.");
    end;

    procedure InsertSecond()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
    end;

    procedure Refill()
    begin
        Rec."Line No." := 10000;
        Rec.Insert();
    end;

    procedure FilterOut()
    begin
        Rec.SetRange("Line No.", 1);
    end;

    procedure Empty()
    begin
        Rec.DeleteAll();
    end;

    var
        Log: Codeunit "FPE Log";
        Hidden: Boolean;
}

page 50109 "N Card FindOnly"
{
    PageType = Card;
    SourceTable = "FPE Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HideUpdFalse; HideUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(HideUpdTrue; HideUpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(HideOnly; HideOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                    end;
                }
                field(ShowUpdFalse; ShowUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(ShowOnly; ShowOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                    end;
                }
                field(MoreRows; MoreRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                    end;
                }
                field(TwoRows; TwoRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(FourRows; FourRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                        CurrPage.Lines.Page.Fourth();
                    end;
                }
                field(UpdFalse; UpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UpdTrue; UpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(FilterUpdFalse; FilterUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.FilterOut();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(DeleteUpdFalse; DeleteUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Empty();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UnfilterOnly; UnfilterOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Unfilter();
                    end;
                }
                field(RefillOnly; RefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                    end;
                }
                field(RefillTwoOnly; RefillTwoOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(RefillTwoStayOnly; RefillTwoStayOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.InsertSecond();
                    end;
                }
                field(HideRefillOnly; HideRefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Refill();
                    end;
                }
            }
            part(Lines; "N Lines FindOnly") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Details; "FPE Find Box")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Fill();
    end;

    var
        HideUpdFalse: Boolean;
        HideUpdTrue: Boolean;
        HideOnly: Boolean;
        ShowUpdFalse: Boolean;
        ShowOnly: Boolean;
        MoreRows: Boolean;
        TwoRows: Boolean;
        FourRows: Boolean;
        UpdFalse: Boolean;
        UpdTrue: Boolean;
        FilterUpdFalse: Boolean;
        DeleteUpdFalse: Boolean;
        UnfilterOnly: Boolean;
        RefillOnly: Boolean;
        RefillTwoOnly: Boolean;
        RefillTwoStayOnly: Boolean;
        HideRefillOnly: Boolean;
}

page 50110 "N List Box"
{
    PageType = ListPart;
    SourceTable = "FPE Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Details)
            {
                Visible = HasLine;
                field(Shown; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        LineNo: Integer;
    begin
        Log.Add('B.find(' + Which + '):' + State());
        Rec.FilterGroup(4);
        if Rec.GetFilter("Line No.") <> '' then
            LineNo := Rec.GetRangeMin("Line No.");
        Rec.FilterGroup(0);
        if not Rec.Get(LineNo) then begin
            Rec."Line No." := LineNo;
            Rec.Insert();
        end;
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('B.row:' + State());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        HasLine := Rec."Line No." <> 0;
        Log.Add('B.curr:' + State());
    end;

    local procedure State() Result: Text
    var
        Group: Integer;
    begin
        Group := Rec.FilterGroup();
        Rec.FilterGroup(4);
        Result := Format(Rec."Line No.") + '[' + Rec.GetFilter("Line No.") + ']';
        Rec.FilterGroup(Group);
    end;

    var
        Log: Codeunit "FPE Log";
        HasLine: Boolean;
}

page 50111 "N Card ListBox"
{
    PageType = Card;
    SourceTable = "FPE Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HideUpdFalse; HideUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(HideUpdTrue; HideUpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(HideOnly; HideOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                    end;
                }
                field(ShowUpdFalse; ShowUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(ShowOnly; ShowOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                    end;
                }
                field(MoreRows; MoreRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                    end;
                }
                field(TwoRows; TwoRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(FourRows; FourRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                        CurrPage.Lines.Page.Fourth();
                    end;
                }
                field(UpdFalse; UpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UpdTrue; UpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(FilterUpdFalse; FilterUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.FilterOut();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(DeleteUpdFalse; DeleteUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Empty();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UnfilterOnly; UnfilterOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Unfilter();
                    end;
                }
                field(RefillOnly; RefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                    end;
                }
                field(RefillTwoOnly; RefillTwoOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(RefillTwoStayOnly; RefillTwoStayOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.InsertSecond();
                    end;
                }
                field(HideRefillOnly; HideRefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Refill();
                    end;
                }
            }
            part(Lines; "FPE Find Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Details; "N List Box")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Fill();
    end;

    var
        HideUpdFalse: Boolean;
        HideUpdTrue: Boolean;
        HideOnly: Boolean;
        ShowUpdFalse: Boolean;
        ShowOnly: Boolean;
        MoreRows: Boolean;
        TwoRows: Boolean;
        FourRows: Boolean;
        UpdFalse: Boolean;
        UpdTrue: Boolean;
        FilterUpdFalse: Boolean;
        DeleteUpdFalse: Boolean;
        UnfilterOnly: Boolean;
        RefillOnly: Boolean;
        RefillTwoOnly: Boolean;
        RefillTwoStayOnly: Boolean;
        HideRefillOnly: Boolean;
}

page 50112 "N Content"
{
    PageType = Card;
    SourceTable = "FPE Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HideUpdFalse; HideUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(HideUpdTrue; HideUpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(HideOnly; HideOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                    end;
                }
                field(ShowUpdFalse; ShowUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(ShowOnly; ShowOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                    end;
                }
                field(MoreRows; MoreRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                    end;
                }
                field(TwoRows; TwoRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(FourRows; FourRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                        CurrPage.Lines.Page.Fourth();
                    end;
                }
                field(UpdFalse; UpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UpdTrue; UpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(FilterUpdFalse; FilterUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.FilterOut();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(DeleteUpdFalse; DeleteUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Empty();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UnfilterOnly; UnfilterOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Unfilter();
                    end;
                }
                field(RefillOnly; RefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                    end;
                }
                field(RefillTwoOnly; RefillTwoOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(RefillTwoStayOnly; RefillTwoStayOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.InsertSecond();
                    end;
                }
                field(HideRefillOnly; HideRefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Refill();
                    end;
                }
            }
            part(Lines; "FPE Find Lines") { ApplicationArea = All; }
            part(Details; "FPE Find Box")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Fill();
    end;

    var
        HideUpdFalse: Boolean;
        HideUpdTrue: Boolean;
        HideOnly: Boolean;
        ShowUpdFalse: Boolean;
        ShowOnly: Boolean;
        MoreRows: Boolean;
        TwoRows: Boolean;
        FourRows: Boolean;
        UpdFalse: Boolean;
        UpdTrue: Boolean;
        FilterUpdFalse: Boolean;
        DeleteUpdFalse: Boolean;
        UnfilterOnly: Boolean;
        RefillOnly: Boolean;
        RefillTwoOnly: Boolean;
        RefillTwoStayOnly: Boolean;
        HideRefillOnly: Boolean;
}

page 50113 "N Two Asks"
{
    PageType = Card;
    SourceTable = "FPE Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HideUpdFalse; HideUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(false);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(HideUpdTrue; HideUpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(HideOnly; HideOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                    end;
                }
                field(ShowUpdFalse; ShowUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(ShowOnly; ShowOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                    end;
                }
                field(MoreRows; MoreRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                    end;
                }
                field(TwoRows; TwoRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(FourRows; FourRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                        CurrPage.Lines.Page.Fourth();
                    end;
                }
                field(UpdFalse; UpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UpdTrue; UpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(FilterUpdFalse; FilterUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.FilterOut();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(DeleteUpdFalse; DeleteUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Empty();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UnfilterOnly; UnfilterOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Unfilter();
                    end;
                }
                field(RefillOnly; RefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                    end;
                }
                field(RefillTwoOnly; RefillTwoOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(RefillTwoStayOnly; RefillTwoStayOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.InsertSecond();
                    end;
                }
                field(HideRefillOnly; HideRefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Refill();
                    end;
                }
            }
            part(Lines; "FPE Find Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Details; "FPE Find Box")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Fill();
    end;

    var
        HideUpdFalse: Boolean;
        HideUpdTrue: Boolean;
        HideOnly: Boolean;
        ShowUpdFalse: Boolean;
        ShowOnly: Boolean;
        MoreRows: Boolean;
        TwoRows: Boolean;
        FourRows: Boolean;
        UpdFalse: Boolean;
        UpdTrue: Boolean;
        FilterUpdFalse: Boolean;
        DeleteUpdFalse: Boolean;
        UnfilterOnly: Boolean;
        RefillOnly: Boolean;
        RefillTwoOnly: Boolean;
        RefillTwoStayOnly: Boolean;
        HideRefillOnly: Boolean;
}

page 50114 "N Host Update"
{
    PageType = Card;
    SourceTable = "FPE Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HideUpdFalse; HideUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(false);
                        CurrPage.Update(false);
                    end;
                }
                field(HideUpdTrue; HideUpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(HideOnly; HideOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                    end;
                }
                field(ShowUpdFalse; ShowUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(ShowOnly; ShowOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                    end;
                }
                field(MoreRows; MoreRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                    end;
                }
                field(TwoRows; TwoRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(FourRows; FourRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                        CurrPage.Lines.Page.Fourth();
                    end;
                }
                field(UpdFalse; UpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UpdTrue; UpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(FilterUpdFalse; FilterUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.FilterOut();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(DeleteUpdFalse; DeleteUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Empty();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UnfilterOnly; UnfilterOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Unfilter();
                    end;
                }
                field(RefillOnly; RefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                    end;
                }
                field(RefillTwoOnly; RefillTwoOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(RefillTwoStayOnly; RefillTwoStayOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.InsertSecond();
                    end;
                }
                field(HideRefillOnly; HideRefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Refill();
                    end;
                }
            }
            part(Lines; "FPE Find Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Details; "FPE Find Box")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Fill();
    end;

    var
        HideUpdFalse: Boolean;
        HideUpdTrue: Boolean;
        HideOnly: Boolean;
        ShowUpdFalse: Boolean;
        ShowOnly: Boolean;
        MoreRows: Boolean;
        TwoRows: Boolean;
        FourRows: Boolean;
        UpdFalse: Boolean;
        UpdTrue: Boolean;
        FilterUpdFalse: Boolean;
        DeleteUpdFalse: Boolean;
        UnfilterOnly: Boolean;
        RefillOnly: Boolean;
        RefillTwoOnly: Boolean;
        RefillTwoStayOnly: Boolean;
        HideRefillOnly: Boolean;
}

page 50115 "N Lines FactBox"
{
    PageType = Card;
    SourceTable = "FPE Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HideUpdFalse; HideUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(HideUpdTrue; HideUpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(HideOnly; HideOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                    end;
                }
                field(ShowUpdFalse; ShowUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(ShowOnly; ShowOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                    end;
                }
                field(MoreRows; MoreRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                    end;
                }
                field(TwoRows; TwoRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(FourRows; FourRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                        CurrPage.Lines.Page.Fourth();
                    end;
                }
                field(UpdFalse; UpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UpdTrue; UpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(FilterUpdFalse; FilterUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.FilterOut();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(DeleteUpdFalse; DeleteUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Empty();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UnfilterOnly; UnfilterOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Unfilter();
                    end;
                }
                field(RefillOnly; RefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                    end;
                }
                field(RefillTwoOnly; RefillTwoOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(RefillTwoStayOnly; RefillTwoStayOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.InsertSecond();
                    end;
                }
                field(HideRefillOnly; HideRefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Refill();
                    end;
                }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "FPE Find Lines") { ApplicationArea = All; }
            part(Details; "FPE Find Box")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Fill();
    end;

    var
        HideUpdFalse: Boolean;
        HideUpdTrue: Boolean;
        HideOnly: Boolean;
        ShowUpdFalse: Boolean;
        ShowOnly: Boolean;
        MoreRows: Boolean;
        TwoRows: Boolean;
        FourRows: Boolean;
        UpdFalse: Boolean;
        UpdTrue: Boolean;
        FilterUpdFalse: Boolean;
        DeleteUpdFalse: Boolean;
        UnfilterOnly: Boolean;
        RefillOnly: Boolean;
        RefillTwoOnly: Boolean;
        RefillTwoStayOnly: Boolean;
        HideRefillOnly: Boolean;
}

page 50116 "N Lines Group"
{
    PageType = ListPart;
    SourceTable = "FPE Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        if not Hidden then
            Found := Rec.Find(Which);
        Log.Add('L.find(' + Which + ')=' + Format(Found, 0, 9) + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('L.next(' + Format(Steps) + ')=' + Format(Moved));
        exit(Moved);
    end;

    procedure Fill()
    begin
        if not Rec.IsEmpty() then
            exit;
        Rec."Line No." := 10000;
        Rec.Insert();
    end;

    procedure Hide(Value: Boolean)
    begin
        Hidden := Value;
    end;

    procedure More()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
        Rec."Line No." := 30000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure OneMore()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure Fourth()
    begin
        Rec."Line No." := 40000;
        Rec.Insert();
        Rec.Get(10000);
    end;

    procedure Unfilter()
    begin
        Rec.SetRange("Line No.");
    end;

    procedure InsertSecond()
    begin
        Rec."Line No." := 20000;
        Rec.Insert();
    end;

    procedure Refill()
    begin
        Rec."Line No." := 10000;
        Rec.Insert();
    end;

    procedure FilterOut()
    begin
        Rec.SetRange("Line No.", 1);
    end;

    procedure Empty()
    begin
        Rec.DeleteAll();
    end;

    var
        Log: Codeunit "FPE Log";
        Hidden: Boolean;
}

page 50117 "N Card Group"
{
    PageType = Card;
    SourceTable = "FPE Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HideUpdFalse; HideUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(HideUpdTrue; HideUpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(HideOnly; HideOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                    end;
                }
                field(ShowUpdFalse; ShowUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(ShowOnly; ShowOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                    end;
                }
                field(MoreRows; MoreRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                    end;
                }
                field(TwoRows; TwoRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(FourRows; FourRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                        CurrPage.Lines.Page.Fourth();
                    end;
                }
                field(UpdFalse; UpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UpdTrue; UpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(FilterUpdFalse; FilterUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.FilterOut();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(DeleteUpdFalse; DeleteUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Empty();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UnfilterOnly; UnfilterOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Unfilter();
                    end;
                }
                field(RefillOnly; RefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                    end;
                }
                field(RefillTwoOnly; RefillTwoOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(RefillTwoStayOnly; RefillTwoStayOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.InsertSecond();
                    end;
                }
                field(HideRefillOnly; HideRefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Refill();
                    end;
                }
            }
            part(Lines; "N Lines Group") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Details; "FPE Find Box")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Fill();
    end;

    var
        HideUpdFalse: Boolean;
        HideUpdTrue: Boolean;
        HideOnly: Boolean;
        ShowUpdFalse: Boolean;
        ShowOnly: Boolean;
        MoreRows: Boolean;
        TwoRows: Boolean;
        FourRows: Boolean;
        UpdFalse: Boolean;
        UpdTrue: Boolean;
        FilterUpdFalse: Boolean;
        DeleteUpdFalse: Boolean;
        UnfilterOnly: Boolean;
        RefillOnly: Boolean;
        RefillTwoOnly: Boolean;
        RefillTwoStayOnly: Boolean;
        HideRefillOnly: Boolean;
}

page 50118 "N Stored Find Box"
{
    PageType = CardPart;
    SourceTable = "FPE Stored Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Details)
            {
                Visible = HasLine;
                field(Shown; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        LineNo: Integer;
    begin
        Log.Add('B.find(' + Which + '):' + State());
        Rec.FilterGroup(4);
        if Rec.GetFilter("Line No.") <> '' then
            LineNo := Rec.GetRangeMin("Line No.");
        Rec.FilterGroup(0);
        if not Rec.Get(LineNo) then begin
            Rec."Line No." := LineNo;
            Rec.Insert();
        end;
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('B.row:' + State());
    end;

    trigger OnAfterGetCurrRecord()
    begin
        HasLine := Rec."Line No." <> 0;
        Log.Add('B.curr:' + State());
    end;

    local procedure State() Result: Text
    var
        Group: Integer;
    begin
        Group := Rec.FilterGroup();
        Rec.FilterGroup(4);
        Result := Format(Rec."Line No.") + '[' + Rec.GetFilter("Line No.") + ']';
        Rec.FilterGroup(Group);
    end;

    var
        Log: Codeunit "FPE Log";
        HasLine: Boolean;
}

page 50119 "N Card StoredFind"
{
    PageType = Card;
    SourceTable = "FPE Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HideUpdFalse; HideUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(HideUpdTrue; HideUpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(HideOnly; HideOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                    end;
                }
                field(ShowUpdFalse; ShowUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(ShowOnly; ShowOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                    end;
                }
                field(MoreRows; MoreRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                    end;
                }
                field(TwoRows; TwoRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(FourRows; FourRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                        CurrPage.Lines.Page.Fourth();
                    end;
                }
                field(UpdFalse; UpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UpdTrue; UpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(FilterUpdFalse; FilterUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.FilterOut();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(DeleteUpdFalse; DeleteUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Empty();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UnfilterOnly; UnfilterOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Unfilter();
                    end;
                }
                field(RefillOnly; RefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                    end;
                }
                field(RefillTwoOnly; RefillTwoOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(RefillTwoStayOnly; RefillTwoStayOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.InsertSecond();
                    end;
                }
                field(HideRefillOnly; HideRefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Refill();
                    end;
                }
            }
            part(Lines; "FPE Find Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Details; "N Stored Find Box")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Fill();
    end;

    var
        HideUpdFalse: Boolean;
        HideUpdTrue: Boolean;
        HideOnly: Boolean;
        ShowUpdFalse: Boolean;
        ShowOnly: Boolean;
        MoreRows: Boolean;
        TwoRows: Boolean;
        FourRows: Boolean;
        UpdFalse: Boolean;
        UpdTrue: Boolean;
        FilterUpdFalse: Boolean;
        DeleteUpdFalse: Boolean;
        UnfilterOnly: Boolean;
        RefillOnly: Boolean;
        RefillTwoOnly: Boolean;
        RefillTwoStayOnly: Boolean;
        HideRefillOnly: Boolean;
}

page 50120 "N Empty"
{
    PageType = Card;
    SourceTable = "FPE Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HideUpdFalse; HideUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(HideUpdTrue; HideUpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(HideOnly; HideOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                    end;
                }
                field(ShowUpdFalse; ShowUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(ShowOnly; ShowOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                    end;
                }
                field(MoreRows; MoreRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                    end;
                }
                field(TwoRows; TwoRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(FourRows; FourRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                        CurrPage.Lines.Page.Fourth();
                    end;
                }
                field(UpdFalse; UpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UpdTrue; UpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(FilterUpdFalse; FilterUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.FilterOut();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(DeleteUpdFalse; DeleteUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Empty();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UnfilterOnly; UnfilterOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Unfilter();
                    end;
                }
                field(RefillOnly; RefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                    end;
                }
                field(RefillTwoOnly; RefillTwoOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(RefillTwoStayOnly; RefillTwoStayOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.InsertSecond();
                    end;
                }
                field(HideRefillOnly; HideRefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Refill();
                    end;
                }
            }
            part(Lines; "FPE Find Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Details; "FPE Find Box")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    var
        HideUpdFalse: Boolean;
        HideUpdTrue: Boolean;
        HideOnly: Boolean;
        ShowUpdFalse: Boolean;
        ShowOnly: Boolean;
        MoreRows: Boolean;
        TwoRows: Boolean;
        FourRows: Boolean;
        UpdFalse: Boolean;
        UpdTrue: Boolean;
        FilterUpdFalse: Boolean;
        DeleteUpdFalse: Boolean;
        UnfilterOnly: Boolean;
        RefillOnly: Boolean;
        RefillTwoOnly: Boolean;
        RefillTwoStayOnly: Boolean;
        HideRefillOnly: Boolean;
}

page 50121 "N Move Find"
{
    PageType = Card;
    SourceTable = "FPE Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HideUpdFalse; HideUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(HideUpdTrue; HideUpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(HideOnly; HideOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                    end;
                }
                field(ShowUpdFalse; ShowUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(ShowOnly; ShowOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(false);
                    end;
                }
                field(MoreRows; MoreRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                    end;
                }
                field(TwoRows; TwoRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(FourRows; FourRows)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.More();
                        CurrPage.Lines.Page.Fourth();
                    end;
                }
                field(UpdFalse; UpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UpdTrue; UpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(FilterUpdFalse; FilterUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.FilterOut();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(DeleteUpdFalse; DeleteUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Empty();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UnfilterOnly; UnfilterOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Unfilter();
                    end;
                }
                field(RefillOnly; RefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                    end;
                }
                field(RefillTwoOnly; RefillTwoOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(RefillTwoStayOnly; RefillTwoStayOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.InsertSecond();
                    end;
                }
                field(HideRefillOnly; HideRefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Hide(true);
                        CurrPage.Lines.Page.Refill();
                    end;
                }
            }
            part(Lines; "FPE Find Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Details; "FPE Find Box")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Fill();
    end;

    trigger OnAfterGetRecord()
    begin
        if Rec."No." = 'H2' then
            CurrPage.Lines.Page.Empty();
    end;

    var
        HideUpdFalse: Boolean;
        HideUpdTrue: Boolean;
        HideOnly: Boolean;
        ShowUpdFalse: Boolean;
        ShowOnly: Boolean;
        MoreRows: Boolean;
        TwoRows: Boolean;
        FourRows: Boolean;
        UpdFalse: Boolean;
        UpdTrue: Boolean;
        FilterUpdFalse: Boolean;
        DeleteUpdFalse: Boolean;
        UnfilterOnly: Boolean;
        RefillOnly: Boolean;
        RefillTwoOnly: Boolean;
        RefillTwoStayOnly: Boolean;
        HideRefillOnly: Boolean;
}

page 50122 "N Move Plain"
{
    PageType = Card;
    SourceTable = "FPE Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(UpdFalse; UpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UpdTrue; UpdTrue)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Update(true);
                    end;
                }
                field(FilterUpdFalse; FilterUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.FilterOut();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(DeleteUpdFalse; DeleteUpdFalse)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Empty();
                        CurrPage.Lines.Page.Update(false);
                    end;
                }
                field(UnfilterOnly; UnfilterOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Unfilter();
                    end;
                }
                field(RefillOnly; RefillOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                    end;
                }
                field(RefillTwoOnly; RefillTwoOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.OneMore();
                    end;
                }
                field(RefillTwoStayOnly; RefillTwoStayOnly)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill();
                        CurrPage.Lines.Page.InsertSecond();
                    end;
                }
            }
            part(Lines; "FPE Plain Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Details; "FPE Find Box")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Fill();
    end;

    trigger OnAfterGetRecord()
    begin
        if Rec."No." = 'H2' then
            CurrPage.Lines.Page.Empty();
    end;

    var
        UpdFalse: Boolean;
        UpdTrue: Boolean;
        FilterUpdFalse: Boolean;
        DeleteUpdFalse: Boolean;
        UnfilterOnly: Boolean;
        RefillOnly: Boolean;
        RefillTwoOnly: Boolean;
        RefillTwoStayOnly: Boolean;
}

