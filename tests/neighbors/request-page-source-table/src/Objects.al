table 77190 "NB RS Row"
{
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Descr; Text[50]) { }
        field(3; Amount; Integer) { }
    }
    keys
    {
        key(PK; Code) { }
    }
}

codeunit 77190 "NB RS Log"
{
    SingleInstance = true;

    var
        Text: Text;
        Rows: Integer;
        May: Boolean;
        Raise: Boolean;
        RefuseFirst: Boolean;
        WriteRow: Boolean;
        OneRowFilter: Boolean;

    procedure Start(NewRows: Integer; NewMay: Boolean; NewRaise: Boolean)
    begin
        Text := '';
        Rows := NewRows;
        May := NewMay;
        Raise := NewRaise;
        RefuseFirst := false;
        WriteRow := false;
        OneRowFilter := false;
    end;

    // The page sets a filter that leaves its first row.
    procedure FilterToOne()
    begin
        OneRowFilter := true;
    end;

    procedure Filters(): Boolean
    begin
        exit(OneRowFilter);
    end;

    // MayClose answers false once, then what Start set.
    procedure RefuseOnce()
    begin
        RefuseFirst := true;
    end;

    procedure WriteAtQueryClose()
    begin
        WriteRow := true;
    end;

    procedure Writes(): Boolean
    begin
        exit(WriteRow);
    end;

    procedure Add(Line: Text)
    begin
        Text += Line + ';';
    end;

    procedure Joined(): Text
    begin
        exit(Text);
    end;

    procedure RowCount(): Integer
    begin
        exit(Rows);
    end;

    procedure MayClose(): Boolean
    begin
        if Raise then
            Error('raised');
        if RefuseFirst then begin
            RefuseFirst := false;
            exit(false);
        end;
        exit(May);
    end;
}

// The reporter's page: one temporary row, a Boolean of the requestpage section, a plain exit.
report 77190 "NB RS Import"
{
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "NB RS Row";
        SourceTableTemporary = true;

        layout
        {
            area(Content)
            {
                group(Options)
                {
                    field(CodeCtl; Rec.Code) { }
                    field(DescrCtl; Rec.Descr) { }
                    field(AmountCtl; Rec.Amount) { }
                    field(FlagCtl; Flag) { }
                }
            }
        }

        var
            Flag: Boolean;

        trigger OnOpenPage()
        begin
            Rec.Init();
            Rec.Code := 'A';
            Rec.Insert();
            Flag := true;
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            Log.Add('query ' + Format(CloseAction) + ' ' + Rec.Descr + ' ' + Format(Flag, 0, 9));
            if CloseAction <> Action::OK then
                exit;
            Log.Add('ok');
        end;
    }

    var
        Log: Codeunit "NB RS Log";

    trigger OnPreReport()
    begin
        Log.Add('run');
    end;
}

// As many temporary rows as the test asks for, and a Text of the requestpage section.
report 77191 "NB RS Rows"
{
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "NB RS Row";
        SourceTableTemporary = true;

        layout
        {
            area(Content)
            {
                field(CodeCtl; Rec.Code) { }
                field(DescrCtl; Rec.Descr) { }
            }
        }

        trigger OnOpenPage()
        var
            I: Integer;
        begin
            for I := 1 to Log.RowCount() do begin
                Rec.Init();
                Rec.Code := Format(I);
                Rec.Insert();
            end;
            if Rec.FindFirst() then;
            if Log.Filters() then
                Rec.SetRange(Code, Rec.Code);
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            Log.Add('query ' + Format(CloseAction) + ' ' + Rec.Code + ' ' + Rec.Descr);
            if Log.Writes() then
                if Rec.Modify() then;
            exit(Log.MayClose());
        end;

        trigger OnClosePage()
        begin
            Log.Add('close ' + Rec.Descr);
        end;
    }

    var
        Log: Codeunit "NB RS Log";

    trigger OnPreReport()
    begin
        Log.Add('run ' + Rec.Descr);
    end;
}

// A section variable on a page that opens without a row, or of a type measured only without a source table.
report 77192 "NB RS No Row"
{
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "NB RS Row";
        SourceTableTemporary = true;

        layout
        {
            area(Content)
            {
                field(TxCtl; Tx) { }
            }
        }

        var
            Tx: Text;

        trigger OnOpenPage()
        begin
            Tx := 'open';
        end;
    }
}

// A data item control, a control over a report variable and OnAfterGetCurrRecord.
report 77194 "NB RS Triggers"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Item; "NB RS Row")
        {
        }
    }

    requestpage
    {
        SourceTable = "NB RS Row";
        SourceTableTemporary = true;

        layout
        {
            area(Content)
            {
                field(GlobalCtl; GlobalText) { }
                field(DescrCtl; Rec.Descr) { }
            }
        }

        trigger OnOpenPage()
        begin
            GlobalText := 'open';
            if Log.RowCount() > 0 then
                Rec.Insert();
        end;

        trigger OnAfterGetCurrRecord()
        begin
            Log.Add('current');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            Log.Add('query ' + Format(CloseAction));
            exit(Log.MayClose());
        end;
    }

    var
        Log: Codeunit "NB RS Log";
        GlobalText: Text;

    trigger OnPreReport()
    begin
        Log.Add('run');
    end;
}

report 77193 "NB RS Code"
{
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "NB RS Row";
        SourceTableTemporary = true;

        layout
        {
            area(Content)
            {
                field(CdCtl; Cd) { }
            }
        }

        var
            Cd: Code[10];

        trigger OnOpenPage()
        begin
            Rec.Insert();
            Cd := 'open';
        end;
    }
}
