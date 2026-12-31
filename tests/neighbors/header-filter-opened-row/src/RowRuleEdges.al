// Shapes beside the row rule: each differs in one fact from a page of RowRule.al and keeps the answer without the rule.
page 77445 "HFN Step List"
{
    PageType = List;
    SourceTable = "HFN Row";

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(StepCtl; Step)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        case Step of
                            'three', 'savethree':
                                Rec.SetRange(Batch, 3);
                            'none', 'savenone':
                                Rec.SetRange(Batch, 8);
                            'orgreater':
                                Rec.SetFilter(Batch, '>=%1|%2', 3, 9);
                            'openend':
                                Rec.SetFilter(Batch, '%1..', 3);
                        end;
                        if Step <> 'noupdate' then
                            CurrPage.Update(CopyStr(Step, 1, 4) = 'save');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Pick)
            {
                trigger OnAction()
                var
                    Picked: Record "HFN Row";
                begin
                    CurrPage.SetSelectionFilter(Picked);
                    Log.Add('sel' + Format(Picked.Count()));
                end;
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Step: Text;

    trigger OnOpenPage()
    begin
        case Log.GetMode() of
            'last':
                Rec.FindLast();
            'filtered':
                Rec.SetRange(Batch, 1);
            'editable':
                begin
                    Rec.SetRange(Batch, 1);
                    CurrPage.Editable := true;
                end;
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec."No.");
    end;
}

page 77446 "HFN Step Sheet"
{
    PageType = Worksheet;
    SourceTable = "HFN Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(StepCtl; Step)
                {
                    trigger OnValidate()
                    var
                        Target: OutStream;
                    begin
                        Log.Add('V');
                        if Step = 'blob' then begin
                            Rec.Picture.CreateOutStream(Target);
                            Target.WriteText('x');
                        end;
                        if Step <> 'plain' then
                            Rec.SetRange("Doc No.", 'D2');
                        CurrPage.Update(false);
                    end;
                }
                field(LastCtl; LastRead) { }
            }
            repeater(Rows)
            {
                field(LineCtl; Rec."Line No.") { }
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Step: Text;
        LastRead: Text;

    trigger OnAfterGetRecord()
    begin
        LastRead := Rec.Short();
        Log.Add(LastRead);
    end;

    procedure SetLines(var Lines: Record "HFN Line" temporary)
    begin
        Rec.Copy(Lines, true);
    end;
}

codeunit 77445 "HFN Row Rule Edge Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "HFN Log";
        SheetStep: Text;

    // The OnValidate calls CurrPage.Update(false) and sets no filter.
    [Test]
    procedure List_NoFilter()
    begin
        RunList('', 3, '', 'plain', false);
    end;

    [Test]
    procedure List_OrWithGreater()
    begin
        RunList('', 3, '', 'orgreater', false);
    end;

    [Test]
    procedure List_OpenRange()
    begin
        RunList('', 3, '', 'openend', false);
    end;

    // The page opened on its last row, and the test goes to the second one.
    [Test]
    procedure List_LaterRowThenGoToKey()
    begin
        RunList('last', 3, 'K002', 'three', false);
    end;

    [Test]
    procedure List_View()
    begin
        RunList('', 3, '', 'three', true);
    end;

    [Test]
    procedure List_41Rows()
    begin
        RunList('', 41, '', 'three', false);
    end;

    // The served form of the tests above: a filter added on the first row.
    [Test]
    procedure List_FilterAdded()
    begin
        RunList('', 3, '', 'three', false);
    end;

    // CurrPage.Update(true) with CurrPage.Editable := true in OnOpenPage.
    [Test]
    procedure List_EditableWithSave()
    begin
        RunList('editable', 3, '', 'savethree', false);
    end;

    // SetSelectionFilter after CurrPage.Update(true) left the view without rows.
    [Test]
    procedure List_SelectionAfterSave_Main()
    begin
        RunList('filtered', 3, '', 'savenone', false);
    end;

    [Test]
    procedure List_Selection()
    begin
        RunList('filtered', 3, '', 'none', false);
    end;

    // The OnValidate writes the Blob of Rec, then filters.
    [Test]
    [HandlerFunctions('SheetHandler')]
    procedure Sheet_BlobWritten()
    begin
        RunSheet('blob');
    end;

    [Test]
    [HandlerFunctions('SheetHandler')]
    procedure Sheet_BlobUntouched()
    begin
        RunSheet('doc');
    end;

    [Test]
    [HandlerFunctions('SheetHandler')]
    procedure Sheet_NoFilter()
    begin
        RunSheet('plain');
    end;

    local procedure RunList(Mode: Text; Rows: Integer; GoTo: Code[20]; Step: Text; View: Boolean)
    var
        P: TestPage "HFN Step List";
    begin
        Log.Start(Rows, Mode);
        if View then
            P.OpenView()
        else
            P.OpenEdit();
        if GoTo <> '' then
            P.GoToKey(GoTo);
        Note(P.NoCtl.Value());
        P.StepCtl.SetValue(Step);
        Note(P.NoCtl.Value());
        P.Pick.Invoke();
        Note(P.NoCtl.Value());
        Done();
    end;

    local procedure RunSheet(NewStep: Text)
    var
        TempLine: Record "HFN Line" temporary;
        P: Page "HFN Step Sheet";
    begin
        SheetStep := NewStep;
        Log.Start(0, '');
        TempLine.Fill(2);
        TempLine.FindFirst();
        P.SetLines(TempLine);
        P.RunModal();
        Done();
    end;

    [ModalPageHandler]
    procedure SheetHandler(var P: TestPage "HFN Step Sheet")
    begin
        Note('open');
        P.StepCtl.SetValue(SheetStep);
        Note(P.LineCtl.Value() + ' ' + P.LastCtl.Value());
    end;

    local procedure Note(Value: Text)
    begin
        Log.Add('[' + Value + ']');
    end;

    local procedure Done()
    var
        Observed: Text;
    begin
        Observed := Log.Take();
        Error(Observed);
    end;
}
