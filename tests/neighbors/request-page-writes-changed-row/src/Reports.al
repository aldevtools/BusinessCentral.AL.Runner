report 50110 "NB Temp"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SourceTable = "NB Plain";
        SourceTableTemporary = true;

        layout
        {
            area(Content)
            {
                field(KeyCtl; Rec.Id) { ApplicationArea = All; }
                field(DescrCtl; Rec.Descr) { ApplicationArea = All; }
                field(VarCtl; Typed)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Descr := 'code';
                    end;
                }
            }
        }

        trigger OnOpenPage()
        begin
            Rec.Id := 1;
            Rec.Descr := 'stored';
            Rec.Insert();
            Ctl.Add('open');
        end;

        trigger OnModifyRecord(): Boolean
        begin
            Ctl.Add('modify ' + Rec.Descr);
            if Ctl.Get('pageError') then
                Error('page refuses');
            exit(not Ctl.Get('veto'));
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Row: Record "NB Plain" temporary;
        begin
            Row.Copy(Rec, true);
            if Row.FindFirst() then;
            Ctl.Add('query ' + Rec.Descr + '/' + Row.Descr);
            exit(true);
        end;
    }

    var
        Ctl: Codeunit "NB Ctl";
        Typed: Text[30];

    trigger OnPreReport()
    begin
        Ctl.Add('pre ' + Rec.Descr);
    end;
}

report 50111 "NB Db"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SourceTable = "NB Plain";
        SourceTableTemporary = false;

        layout
        {
            area(Content)
            {
                field(KeyCtl; Rec.Id) { ApplicationArea = All; }
                field(DescrCtl; Rec.Descr) { ApplicationArea = All; }
                field(VarCtl; Typed)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Descr := 'code';
                    end;
                }
            }
        }

        trigger OnOpenPage()
        begin
            Ctl.Add('open');
        end;

        trigger OnModifyRecord(): Boolean
        begin
            Ctl.Add('modify ' + Rec.Descr);
            if Ctl.Get('pageError') then
                Error('page refuses');
            exit(not Ctl.Get('veto'));
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Row: Record "NB Plain";
        begin
            if Row.FindFirst() then;
            Ctl.Add('query ' + Rec.Descr + '/' + Row.Descr);
            exit(true);
        end;
    }

    var
        Ctl: Codeunit "NB Ctl";
        Typed: Text[30];

    trigger OnPreReport()
    begin
        Ctl.Add('pre ' + Rec.Descr);
    end;
}

report 50112 "NB TempCoded"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SourceTable = "NB Coded";
        SourceTableTemporary = true;

        layout
        {
            area(Content)
            {
                field(KeyCtl; Rec.Id) { ApplicationArea = All; }
                field(DescrCtl; Rec.Descr) { ApplicationArea = All; }
                field(VarCtl; Typed)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Descr := 'code';
                    end;
                }
            }
        }

        trigger OnOpenPage()
        begin
            Rec.Id := 1;
            Rec.Descr := 'stored';
            Rec.Insert();
            Ctl.Add('open');
        end;

        trigger OnModifyRecord(): Boolean
        begin
            Ctl.Add('modify ' + Rec.Descr);
            if Ctl.Get('pageError') then
                Error('page refuses');
            exit(not Ctl.Get('veto'));
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Row: Record "NB Coded" temporary;
        begin
            Row.Copy(Rec, true);
            if Row.FindFirst() then;
            Ctl.Add('query ' + Rec.Descr + '/' + Row.Descr);
            exit(true);
        end;
    }

    var
        Ctl: Codeunit "NB Ctl";
        Typed: Text[30];

    trigger OnPreReport()
    begin
        Ctl.Add('pre ' + Rec.Descr);
    end;
}

report 50113 "NB DbCoded"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SourceTable = "NB Coded";
        SourceTableTemporary = false;

        layout
        {
            area(Content)
            {
                field(KeyCtl; Rec.Id) { ApplicationArea = All; }
                field(DescrCtl; Rec.Descr) { ApplicationArea = All; }
                field(VarCtl; Typed)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Descr := 'code';
                    end;
                }
            }
        }

        trigger OnOpenPage()
        begin
            Ctl.Add('open');
        end;

        trigger OnModifyRecord(): Boolean
        begin
            Ctl.Add('modify ' + Rec.Descr);
            if Ctl.Get('pageError') then
                Error('page refuses');
            exit(not Ctl.Get('veto'));
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Row: Record "NB Coded";
        begin
            if Row.FindFirst() then;
            Ctl.Add('query ' + Rec.Descr + '/' + Row.Descr);
            exit(true);
        end;
    }

    var
        Ctl: Codeunit "NB Ctl";
        Typed: Text[30];

    trigger OnPreReport()
    begin
        Ctl.Add('pre ' + Rec.Descr);
    end;
}

report 50114 "NB TempLocked"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SourceTable = "NB Plain";
        SourceTableTemporary = true;
        ModifyAllowed = false;

        layout
        {
            area(Content)
            {
                field(KeyCtl; Rec.Id) { ApplicationArea = All; }
                field(DescrCtl; Rec.Descr) { ApplicationArea = All; }
                field(VarCtl; Typed)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Descr := 'code';
                    end;
                }
            }
        }

        trigger OnOpenPage()
        begin
            Rec.Id := 1;
            Rec.Descr := 'stored';
            Rec.Insert();
            Ctl.Add('open');
        end;

        trigger OnModifyRecord(): Boolean
        begin
            Ctl.Add('modify ' + Rec.Descr);
            if Ctl.Get('pageError') then
                Error('page refuses');
            exit(not Ctl.Get('veto'));
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Row: Record "NB Plain" temporary;
        begin
            Row.Copy(Rec, true);
            if Row.FindFirst() then;
            Ctl.Add('query ' + Rec.Descr + '/' + Row.Descr);
            exit(true);
        end;
    }

    var
        Ctl: Codeunit "NB Ctl";
        Typed: Text[30];

    trigger OnPreReport()
    begin
        Ctl.Add('pre ' + Rec.Descr);
    end;
}

report 50115 "NB DbLocked"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SourceTable = "NB Plain";
        SourceTableTemporary = false;
        ModifyAllowed = false;

        layout
        {
            area(Content)
            {
                field(KeyCtl; Rec.Id) { ApplicationArea = All; }
                field(DescrCtl; Rec.Descr) { ApplicationArea = All; }
                field(VarCtl; Typed)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Descr := 'code';
                    end;
                }
            }
        }

        trigger OnOpenPage()
        begin
            Ctl.Add('open');
        end;

        trigger OnModifyRecord(): Boolean
        begin
            Ctl.Add('modify ' + Rec.Descr);
            if Ctl.Get('pageError') then
                Error('page refuses');
            exit(not Ctl.Get('veto'));
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Row: Record "NB Plain";
        begin
            if Row.FindFirst() then;
            Ctl.Add('query ' + Rec.Descr + '/' + Row.Descr);
            exit(true);
        end;
    }

    var
        Ctl: Codeunit "NB Ctl";
        Typed: Text[30];

    trigger OnPreReport()
    begin
        Ctl.Add('pre ' + Rec.Descr);
    end;
}
