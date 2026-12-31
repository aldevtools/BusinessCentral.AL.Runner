// The extension's own control, and its OnAfterValidate of a control of the page; both run one body (as `RunBody` of the page).

pageextension 88583 "XB HXQ Ext" extends "XA HXQ Host"
{
    layout
    {
        addfirst(Content)
        {
            field(ExtCtl; ExtText)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    RunExtBody(ExtText);
                end;
            }
        }
        modify(PickCtl)
        {
            trigger OnAfterValidate()
            begin
                RunExtBody(PickText);
            end;
        }
    }

    trigger OnOpenPage()
    begin
        OnExtOpened();
    end;

    var
        ExtText: Text;

    [IntegrationEvent(false, false)]
    local procedure OnExtOpened()
    begin
    end;

    local procedure RunExtBody(Body: Text)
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

codeunit 88583 "XB HXQ Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"XA HXQ Host", 'OnExtOpened', '', false, false)]
    local procedure OnHostExtOpened()
    var
        Log: Codeunit "XA HXQ Log";
    begin
        Log.Add('X');
    end;
}
