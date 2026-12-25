table 50103 "NB Global"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Descr; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    var
        Other: Record "NB Other";
        Ctl: Codeunit "NB Ctl";
    begin
        Ctl.Add('tableModify');
        if Ctl.Get('nested') then begin
            Other.Get(1);
            Other.Descr := 'nested';
            Other.Modify(true);
        end;
    end;
}

table 50104 "NB NoDbEvents"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Descr; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    var
        Other: Record "NB Other";
        Ctl: Codeunit "NB Ctl";
    begin
        Ctl.Add('tableModify');
        if Ctl.Get('nested') then begin
            Other.Get(1);
            Other.Descr := 'nested';
            Other.Modify(true);
        end;
    end;
}

table 50105 "NB Other"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Descr; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    var
        Other: Record "NB Other";
        Ctl: Codeunit "NB Ctl";
    begin
        Ctl.Add('tableModify');
        if false then begin
            Other.Get(1);
            Other.Descr := 'nested';
            Other.Modify(true);
        end;
    end;
}

table 50106 "NB Bare"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Descr; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 50103 "NB Global Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetGlobalTableTriggerMask', '', false, false)]
    local procedure Mask(TableId: Integer; var TableTriggerMask: Integer)
    begin
        if TableId in [Database::"NB Global", Database::"NB NoDbEvents", Database::"NB Other"] then
            TableTriggerMask := 15;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId in [Database::"NB Global", Database::"NB Other"] then
            OnDatabaseModify := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnGlobalModify', '', false, false)]
    local procedure GlobalModify(RecRef: RecordRef; xRecRef: RecordRef)
    var
        Ctl: Codeunit "NB Ctl";
    begin
        Ctl.Add(StrSubstNo('global %1 was %2', RecRef.Field(2).Value(), xRecRef.Field(2).Value()));
        if Ctl.Get('globalError') then
            Error('global refuses');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseModify', '', false, false)]
    local procedure DatabaseModify(RecRef: RecordRef)
    var
        Ctl: Codeunit "NB Ctl";
    begin
        Ctl.Add('database ' + Format(RecRef.Number()));
    end;
}

report 50116 "NB RGlobal"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SourceTable = "NB Global";
        SourceTableTemporary = false;

        layout
        {
            area(Content)
            {
                field(DescrCtl; Rec.Descr) { ApplicationArea = All; }
            }
        }

        trigger OnOpenPage()
        begin
            Ctl.Add('open');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            Ctl.Add('query ' + Rec.Descr);
            exit(true);
        end;
    }

    var
        Ctl: Codeunit "NB Ctl";
}

report 50117 "NB RNoDbEvents"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SourceTable = "NB NoDbEvents";
        SourceTableTemporary = false;

        layout
        {
            area(Content)
            {
                field(DescrCtl; Rec.Descr) { ApplicationArea = All; }
            }
        }

        trigger OnOpenPage()
        begin
            Ctl.Add('open');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            Ctl.Add('query ' + Rec.Descr);
            exit(true);
        end;
    }

    var
        Ctl: Codeunit "NB Ctl";
}

report 50118 "NB RDbBare"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SourceTable = "NB Bare";
        SourceTableTemporary = false;

        layout
        {
            area(Content)
            {
                field(DescrCtl; Rec.Descr) { ApplicationArea = All; }
            }
        }

        trigger OnOpenPage()
        begin
            Ctl.Add('open');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            Ctl.Add('query ' + Rec.Descr);
            exit(true);
        end;
    }

    var
        Ctl: Codeunit "NB Ctl";
}

report 50119 "NB RTempBare"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SourceTable = "NB Bare";
        SourceTableTemporary = true;

        layout
        {
            area(Content)
            {
                field(DescrCtl; Rec.Descr) { ApplicationArea = All; }
            }
        }

        trigger OnOpenPage()
        begin
            Rec.Id := 1;
            Rec.Descr := 'stored';
            Rec.Insert();
            Ctl.Add('open');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            Ctl.Add('query ' + Rec.Descr);
            exit(true);
        end;
    }

    var
        Ctl: Codeunit "NB Ctl";
}

page 50130 "NB Card"
{
    PageType = Card;
    SourceTable = "NB Global";

    layout
    {
        area(Content)
        {
            field(DescrCtl; Rec.Descr) { ApplicationArea = All; }
        }
    }
}
