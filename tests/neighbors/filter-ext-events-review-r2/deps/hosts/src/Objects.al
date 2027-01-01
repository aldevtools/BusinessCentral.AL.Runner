// Hosts whose control validation runs one statement kind that can change the row, the filters or the state of the page.

enum 88581 "XA HXQ Doc"
{
    Extensible = false;

    value(0; Quote) { Caption = 'Quote'; }
    value(1; "Order") { Caption = 'Order'; }
    value(2; "Return Order") { Caption = 'Return Order'; }
}

table 88581 "XA HXQ Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; DocType; Enum "XA HXQ Doc") { }
        field(3; IsHist; Boolean) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(Doc; DocType) { }
    }

    procedure Fill()
    var
        I: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for I := 1 to 6 do begin
            Rec.Init();
            Rec.Id := I;
            Rec.DocType := "XA HXQ Doc".FromInteger((I - 1) mod 3);
            Rec.IsHist := I mod 3 = 0;
            Rec.Insert();
        end;
    end;
}

codeunit 88581 "XA HXQ Log"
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

codeunit 88582 "XA HXQ Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"XA HXQ Host", 'OnOpened', '', false, false)]
    local procedure OnHostOpened()
    var
        Log: Codeunit "XA HXQ Log";
    begin
        Log.Add('E');
    end;

    [EventSubscriber(ObjectType::Page, Page::"XA HXQ Own Event", 'OnOpened', '', false, false)]
    local procedure OnOwnOpened()
    var
        Log: Codeunit "XA HXQ Log";
    begin
        Log.Add('E');
    end;
}

page 88581 "XA HXQ Host"
{
    PageType = Worksheet;
    SourceTable = "XA HXQ Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(BaseCtl; BaseText)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    RunBody(BaseText);
                end;
            }
            field(PickCtl; PickText)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                end;
            }
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocCtl; Rec.DocType) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Fill();
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
            action(Nop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Fill();
        Rec.Get(3);
        OnOpened();
    end;

    protected var
        PickText: Text;

    var
        BaseText: Text;

    [IntegrationEvent(false, false)]
    local procedure OnOpened()
    begin
    end;

    procedure RunBody(Body: Text)
    var
        Line: Record "XA HXQ Line";
        StopErr: Label 'Stop here.', Locked = true;
    begin
        case Body of
            'Delete': Rec.Delete();
            'DeleteAll': Rec.DeleteAll();
            'DeleteBack':
                begin
                    Rec.Get(5);
                    Rec.Delete();
                    Rec.Get(3);
                end;
            'GetOther': Rec.Get(5);
            'GetBack':
                begin
                    Rec.Get(5);
                    Rec.Get(3);
                end;
            'Next': Rec.Next();
            'Prev': Rec.Next(-1);
            'NextBack':
                begin
                    Rec.Next();
                    Rec.Next(-1);
                end;
            'FindFirst': Rec.FindFirst();
            'FindLast': Rec.FindLast();
            'FindSame': Rec.Find('=');
            'Reset': Rec.Reset();
            'RangeReset':
                begin
                    Rec.SetRange(Id, 2, 5);
                    Rec.Reset();
                end;
            'RangeIn': Rec.SetRange(Id, 2, 5);
            'RangeOut': Rec.SetRange(Id, 4, 6);
            'RangeHist': Rec.SetRange(IsHist, true);
            'RangeDoc': Rec.SetRange(DocType, Rec.DocType::"Return Order");
            'Group2':
                begin
                    Rec.FilterGroup(2);
                    Rec.SetRange(Id, 2, 5);
                    Rec.FilterGroup(0);
                end;
            'GroupLeft':
                begin
                    Rec.FilterGroup(2);
                    Rec.SetRange(Id, 2, 5);
                end;
            'SetView': Rec.SetView('sorting(Id) order(descending)');
            'Descending': Rec.Ascending(false);
            'Key': Rec.SetCurrentKey(DocType);
            'RecFilter': Rec.SetRecFilter();
            'Mark': Rec.Mark(true);
            'MarkedOnly':
                begin
                    Rec.Mark(true);
                    Rec.MarkedOnly(true);
                end;
            'InsertLast':
                begin
                    Rec.Id := 7;
                    Rec.Insert();
                end;
            'InsertFront':
                begin
                    Rec.Id := 0;
                    Rec.Insert();
                end;
            'InsertBack':
                begin
                    Rec.Id := 7;
                    Rec.Insert();
                    Rec.Get(3);
                end;
            'Modify':
                begin
                    Rec.IsHist := not Rec.IsHist;
                    Rec.Modify();
                end;
            'ModifyBack':
                begin
                    Rec.Get(5);
                    Rec.IsHist := true;
                    Rec.Modify();
                    Rec.Get(3);
                end;
            'ModifyAll': Rec.ModifyAll(IsHist, true);
            'Rename': Rec.Rename(7);
            'Assign': Rec.IsHist := not Rec.IsHist;
            'AssignKey': Rec.Id := 5;
            'Init': Rec.Init();
            'ClearRec': Clear(Rec);
            'SetPosition': Rec.SetPosition('Id=CONST(5)');
            'CopyOther':
                begin
                    Line.Id := 5;
                    Line.SetRange(Id, 2, 5);
                    Rec.Copy(Line);
                end;
            'UpdateFalse': CurrPage.Update(false);
            'UpdateTrue': CurrPage.Update(true);
            'AssignUpdate':
                begin
                    Rec.IsHist := not Rec.IsHist;
                    CurrPage.Update(true);
                end;
            'MoveUpdate':
                begin
                    Rec.FindLast();
                    CurrPage.Update(false);
                end;
            'MoveUpdateTrue':
                begin
                    Rec.FindLast();
                    CurrPage.Update(true);
                end;
            'Save': CurrPage.SaveRecord();
            'AssignSave':
                begin
                    Rec.IsHist := not Rec.IsHist;
                    CurrPage.SaveRecord();
                end;
            'Activate': CurrPage.Activate();
            'SelectionFilter': CurrPage.SetSelectionFilter(Rec);
            'Editable': CurrPage.Editable := false;
            'Commit': Commit();
            'Close': CurrPage.Close();
            'Error': Error(StopErr);
            'MoveError':
                begin
                    Rec.FindLast();
                    Error(StopErr);
                end;
        end;
    end;
}

page 88582 "XA HXQ Own Event"
{
    PageType = Worksheet;
    SourceTable = "XA HXQ Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(MoveCtl; MoveText)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    Rec.FindLast();
                end;
            }
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocCtl; Rec.DocType) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Fill();
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
            action(Nop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Fill();
        Rec.Get(3);
        OnOpened();
    end;

    var
        MoveText: Text;

    [IntegrationEvent(false, false)]
    local procedure OnOpened()
    begin
    end;
}
