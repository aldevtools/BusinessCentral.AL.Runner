page 77430 "HFN Base"
{
    PageType = List;
    SourceTable = "HFN Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(SelCtl; Sel)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Log.Apply(Rec, Sel);
                        if Log.GetMode() = 'saverec' then
                            CurrPage.SaveRecord();
                        CurrPage.Update(Log.GetMode() = 'updtrue');
                        Log.Add('v');
                    end;
                }
                field(NoteCtl; Note) { }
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
            action(Act)
            {
                trigger OnAction()
                begin
                    Log.Add('A' + Rec."No.");
                end;
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Sel: Integer;
        Note: Text;

    trigger OnOpenPage()
    begin
        Sel := 1;
        Log.Apply(Rec, Sel);
        if Log.GetMode() = 'mid' then
            Rec.Get(Log.Code3('K', (Log.Rows() + 1) div 2));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec."No.");
    end;
}

page 77431 "HFN Saved"
{
    PageType = List;
    SourceTable = "HFN Row";
    DelayedInsert = true;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(SelCtl; Sel)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Log.Apply(Rec, Sel);
                        CurrPage.Update(false);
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
            action(Act)
            {
                trigger OnAction()
                begin
                    Log.Add('A' + Rec."No.");
                end;
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Sel: Integer;

    trigger OnOpenPage()
    begin
        if Sel = 0 then
            Sel := 1;
        Log.Apply(Rec, Sel);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec."No.");
    end;
}

// No DelayedInsert.
page 77432 "HFN NoDI"
{
    PageType = List;
    SourceTable = "HFN Row";

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(SelCtl; Sel)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Log.Apply(Rec, Sel);
                        CurrPage.Update(false);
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
            action(Act)
            {
                trigger OnAction()
                begin
                    Log.Add('A' + Rec."No.");
                end;
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Sel: Integer;

    trigger OnOpenPage()
    begin
        Sel := 1;
        Log.Apply(Rec, Sel);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec."No.");
    end;
}

// OnAfterGetCurrRecord added.
page 77433 "HFN Curr"
{
    PageType = List;
    SourceTable = "HFN Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(SelCtl; Sel)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Log.Apply(Rec, Sel);
                        CurrPage.Update(false);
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
            action(Act)
            {
                trigger OnAction()
                begin
                    Log.Add('A' + Rec."No.");
                end;
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Sel: Integer;

    trigger OnOpenPage()
    begin
        Sel := 1;
        Log.Apply(Rec, Sel);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

// OnAfterGetCurrRecord and OnNewRecord.
page 77434 "HFN CurrOnly"
{
    PageType = List;
    SourceTable = "HFN Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(SelCtl; Sel)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Log.Apply(Rec, Sel);
                        CurrPage.Update(false);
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
            action(Act)
            {
                trigger OnAction()
                begin
                    Log.Add('A' + Rec."No.");
                end;
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Sel: Integer;

    trigger OnOpenPage()
    begin
        Sel := 1;
        Log.Apply(Rec, Sel);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

// OnAfterGetRecord alone.
page 77435 "HFN NoNew"
{
    PageType = List;
    SourceTable = "HFN Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(SelCtl; Sel)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Log.Apply(Rec, Sel);
                        CurrPage.Update(false);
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
            action(Act)
            {
                trigger OnAction()
                begin
                    Log.Add('A' + Rec."No.");
                end;
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Sel: Integer;

    trigger OnOpenPage()
    begin
        Sel := 1;
        Log.Apply(Rec, Sel);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec."No.");
    end;
}

page 77436 "HFN Sheet"
{
    PageType = Worksheet;
    SourceTable = "HFN Row";
    SourceTableTemporary = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(SelCtl; Sel)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Log.Apply(Rec, Sel);
                        CurrPage.Update(false);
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
            action(Act)
            {
                trigger OnAction()
                begin
                    Log.Add('A' + Rec."No.");
                end;
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Sel: Integer;

    trigger OnOpenPage()
    begin
        Sel := 1;
        Log.Fill(Rec, Log.Rows());
        Log.Apply(Rec, Sel);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec."No.");
    end;
}

// Served: InsertAllowed = false.
page 77437 "HFN NoInsert"
{
    PageType = List;
    SourceTable = "HFN Row";
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(SelCtl; Sel)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Log.Apply(Rec, Sel);
                        CurrPage.Update(false);
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Sel: Integer;

    trigger OnOpenPage()
    begin
        Sel := 1;
        Log.Apply(Rec, Sel);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec."No.");
    end;
}

// Keeps main's answer: SourceTableView.
page 77438 "HFN Viewed"
{
    PageType = List;
    SourceTable = "HFN Row";
    SourceTableView = sorting("No.");

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(SelCtl; Sel)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Log.Apply(Rec, Sel);
                        CurrPage.Update(false);
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Sel: Integer;

    trigger OnOpenPage()
    begin
        Sel := 1;
        Log.Apply(Rec, Sel);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec."No.");
    end;
}

// Keeps main's answer: CurrPage.Editable(false).
page 77439 "HFN ReadOnlyRun"
{
    PageType = List;
    SourceTable = "HFN Row";
    
    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(SelCtl; Sel)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Log.Apply(Rec, Sel);
                        CurrPage.Update(false);
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Sel: Integer;

    trigger OnOpenPage()
    begin
        Sel := 1;
        Log.Apply(Rec, Sel);
        CurrPage.Editable(false);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec."No.");
    end;
}

// Served: Editable = false shows no new-row line.
page 77440 "HFN ReadOnly"
{
    PageType = List;
    SourceTable = "HFN Row";
    Editable = false;
    
    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(SelCtl; Sel)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Log.Apply(Rec, Sel);
                        CurrPage.Update(false);
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Sel: Integer;

    trigger OnOpenPage()
    begin
        Sel := 1;
        Log.Apply(Rec, Sel);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec."No.");
    end;
}

// Served: the modal temporary Worksheet that cannot insert, its filter on the only key field.
page 77441 "HFN ModalSheet"
{
    PageType = Worksheet;
    SourceTable = "HFN Row";
    InsertAllowed = false;
    SourceTableTemporary = true;
    
    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(SelCtl; Sel)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        case Log.GetMode() of
                            'g2', 'later':
                                begin
                                    Rec.FilterGroup(2);
                                    Rec.SetFilter("No.", '>K001');
                                    Rec.FilterGroup(0);
                                end;
                            'group':
                                begin
                                    Rec.SetRange("No.");
                                    Rec.FilterGroup(2);
                                    Rec.SetFilter("No.", '>K001');
                                    Rec.FilterGroup(0);
                                end;
                            'remove':
                                Rec.SetRange("No.");
                            'upd':
                                if Sel = 9 then
                                    Rec.SetRange("No.", 'Z')
                                else
                                    Rec.SetRange("No.", 'K001');
                            else
                                Rec.SetFilter("No.", '>K001');
                        end;
                        if Log.GetMode() = 'upd' then
                            CurrPage.Update()
                        else
                            CurrPage.Update(false);
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Sel: Integer;

    trigger OnOpenPage()
    begin
        Sel := 1;
        Log.Fill(Rec, Log.Rows());
        // The reporter's shape: the same key field filtered in group 2 at the open and by the header control.
        case Log.GetMode() of
            'g2', 'later':
                begin
                    Rec.FilterGroup(2);
                    Rec.SetFilter("No.", '>A003');
                    Rec.FilterGroup(0);
                end;
            'group', 'remove':
                Rec.SetFilter("No.", '>A003');
        end;
        if Log.GetMode() in ['g2', 'group', 'remove'] then
            Rec.FindFirst();
        if Log.GetMode() = 'later' then
            Rec.Get('K001');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec."No.");
    end;
}
