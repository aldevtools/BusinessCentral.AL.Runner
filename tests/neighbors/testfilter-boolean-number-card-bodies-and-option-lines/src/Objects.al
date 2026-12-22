table 52000 "TF3 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
        field(3; Opt; Option) { OptionMembers = Quote,"Order",Invoice; }
        field(4; Num; Integer) { }
        field(5; Tag; Code[10]) { }
        field(6; Txt; Text[30]) { }
        field(7; Grade; Option) { OptionMembers = Low,High; }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(Sec; Flag) { }
    }

    procedure Seed()
    var
        Child: Record "TF3 Child";
    begin
        DeleteAll();
        Child.DeleteAll();
        AddRow(1, false, Opt::Quote, 10, 'A1', 'Alpha one');
        AddRow(2, true, Opt::"Order", 20, 'B2', 'Beta two');
        AddRow(3, false, Opt::"Order", 30, 'C3', 'Gamma');
        AddRow(4, true, Opt::Invoice, 40, 'D4', 'Delta');
        Child.Id := 1; Child.RowId := 1; Child.Label := 'k1'; Child.Insert();
        Child.Id := 2; Child.RowId := 2; Child.Label := 'k2'; Child.Insert();
        Child.Id := 3; Child.RowId := 4; Child.Label := 'k4'; Child.Insert();
    end;

    local procedure AddRow(NewId: Integer; NewFlag: Boolean; NewOpt: Option; NewNum: Integer; NewTag: Code[10]; NewTxt: Text[30])
    var
        Row: Record "TF3 Row";
    begin
        Row.Init();
        Row.Id := NewId;
        Row.Flag := NewFlag;
        Row.Opt := NewOpt;
        Row.Num := NewNum;
        Row.Tag := NewTag;
        Row.Txt := NewTxt;
        Row.Insert();
    end;
}

table 52001 "TF3 Child"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; RowId; Integer) { }
        field(3; Label; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 52002 "TF3 Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ' ';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Clear(Entries);
        exit(Result);
    end;
}

page 52003 "TF3 Card"
{
    PageType = Card;
    SourceTable = "TF3 Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
                field(TxtCtl; Rec.Txt) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetRangeOnly)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
            action(AssignOtherModifyAct)
            {
                trigger OnAction()
                var
                    Other: Record "TF3 Row";
                begin
                    Rec.SetRange(Flag, true);
                    Other.Get(3);
                    Other.Txt := 'M';
                    Other.Modify();
                end;
            }
            action(AssignFromFieldAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := Rec.Tag;
                    Rec.Modify();
                end;
            }
            action(SetRangeFromVarAct)
            {
                trigger OnAction()
                var
                    V: Boolean;
                begin
                    V := true;
                    Rec.SetRange(Flag, V);
                end;
            }
            action(GetFromFieldAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    if Rec.Get(Rec.Id + 1) then;
                end;
            }
            action(ModifyTrueAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := 'M';
                    Rec.Modify(true);
                end;
            }
            action(GetOtherAct)
            {
                trigger OnAction()
                var
                    Other: Record "TF3 Row";
                begin
                    Rec.SetRange(Flag, true);
                    Other.Get(2);
                end;
            }
            action(NextOtherAct)
            {
                trigger OnAction()
                var
                    Other: Record "TF3 Row";
                begin
                    Rec.SetRange(Flag, true);
                    Other.SetRange(Flag, true);
                    if Other.Next() = 0 then;
                end;
            }
            action(ModifyOtherAct)
            {
                trigger OnAction()
                var
                    Other: Record "TF3 Row";
                begin
                    Rec.SetRange(Flag, true);
                    if Other.FindFirst() then begin
                        Other.Txt := 'M';
                        Other.Modify();
                    end;
                end;
            }
            action(ModifyCopyAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    ModifyCopy(Rec);
                end;
            }
            action(UpdateTrueAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    CurrPage.Update(true);
                end;
            }
            action(SaveRecordAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    CurrPage.SaveRecord();
                end;
            }
            action(InsertOtherAct)
            {
                trigger OnAction()
                var
                    Other: Record "TF3 Row";
                begin
                    Rec.SetRange(Flag, true);
                    Other.Id := 7;
                    Other.Insert();
                end;
            }
            action(DeleteOtherAct)
            {
                trigger OnAction()
                var
                    Other: Record "TF3 Row";
                begin
                    Rec.SetRange(Flag, true);
                    if Other.Get(3) then
                        Other.Delete();
                end;
            }
            action(RenameOtherAct)
            {
                trigger OnAction()
                var
                    Other: Record "TF3 Row";
                begin
                    Rec.SetRange(Flag, true);
                    if Other.Get(3) then
                        Other.Rename(8);
                end;
            }
            action(FindFirstAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    if Rec.FindFirst() then;
                end;
            }
            action(FindLastAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    if Rec.FindLast() then;
                end;
            }
            action(GetOne)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Get(1);
                end;
            }
            action(NextAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    if Rec.Next() = 0 then;
                end;
            }
            action(ModifyTxt)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := 'M';
                    Rec.Modify();
                end;
            }
            action(DescendingAct)
            {
                trigger OnAction()
                begin
                    Rec.Ascending(false);
                    Rec.SetRange(Flag, true);
                end;
            }
            action(OtherKeyAct)
            {
                trigger OnAction()
                begin
                    Rec.SetCurrentKey(Flag);
                    Rec.SetRange(Flag, true);
                end;
            }
            action(MarkedOnlyAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.MarkedOnly(true);
                end;
            }
            action(Group2Act)
            {
                trigger OnAction()
                begin
                    Rec.FilterGroup(2);
                    Rec.SetRange(Flag, true);
                    Rec.FilterGroup(0);
                end;
            }
            action(OptionAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Opt, Rec.Opt::"Order");
                end;
            }
            action(CodeAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Tag, 'B2');
                end;
            }
            action(TwoFiltersAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.SetRange(Num, 10, 50);
                end;
            }
            action(IdNineAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Id, 9);
                end;
            }
            action(FlagFalseAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, false);
                end;
            }
            action(NumTwentyAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Num, 30);
                end;
            }
        }
    }

    local procedure ModifyCopy(Copy: Record "TF3 Row")
    begin
        Copy.Txt := 'M';
        Copy.Modify();
    end;
}

page 52004 "TF3 Kids"
{
    PageType = ListPart;
    SourceTable = "TF3 Child";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LabelCtl; Rec.Label) { }
            }
        }
    }
}

page 52005 "TF3 Part Card"
{
    PageType = Card;
    SourceTable = "TF3 Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
            part(Kids; "TF3 Kids")
            {
                SubPageLink = RowId = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetRangeOnly)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

page 52006 "TF3 Events Card"
{
    PageType = Card;
    SourceTable = "TF3 Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetRangeOnly)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
            action(FindFirstAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    if Rec.FindFirst() then;
                end;
            }
        }
    }

    var
        Log: Codeunit "TF3 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Format(Rec.Id));
    end;
}

page 52007 "TF3 Ext Card"
{
    PageType = Card;
    SourceTable = "TF3 Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetRangeOnly)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

pageextension 52008 "TF3 Ext Card Ext" extends "TF3 Ext Card"
{
    trigger OnOpenPage()
    begin
    end;
}

page 52009 "TF3 Sub Card"
{
    PageType = Card;
    SourceTable = "TF3 Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetRangeOnly)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

codeunit 52010 "TF3 Subs"
{
    [EventSubscriber(ObjectType::Page, Page::"TF3 Sub Card", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure OnAfterGetCurrRecordEvent(var Rec: Record "TF3 Row")
    begin
    end;
}

page 52011 "TF3 List"
{
    PageType = List;
    SourceTable = "TF3 Row";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { }
                field(FlagCtl; Rec.Flag) { }
                field(NumCtl; Rec.Num) { }
            }
        }
    }
}

page 52012 "TF3 Editable List"
{
    PageType = List;
    SourceTable = "TF3 Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { }
                field(FlagCtl; Rec.Flag) { }
                field(OptCtl; Rec.Opt) { }
                field(NumCtl; Rec.Num) { }
            }
        }
    }
}
