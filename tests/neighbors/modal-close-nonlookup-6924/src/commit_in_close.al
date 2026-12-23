// Neighbors of a Commit in OnQueryClosePage / OnClosePage of a page and of a part, after a ModalPageHandler raised an error (corpus probe
// ModalCommit.al, cells named like the tests here; assumption modal-handler-error-close-outside-lookup). Objects and expected values are the
// probe's: `Msg` is text;code;trace;PRE row;CW row;row count. A Commit that ran commits the rows written before it; the error stays.

table 69400 "NB CM Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 69401 "NB CM Trace"
{
    SingleInstance = true;

    procedure Reset(AllowedSources: Text; CommitLocation: Text; Write: Boolean)
    begin
        Trace := '';
        Allowed := ',' + AllowedSources + ',';
        CommitAt := CommitLocation;
        WriteFirst := Write;
    end;

    procedure Add(Source: Text; CloseAction: Action)
    begin
        Mark(Source + ':' + Format(CloseAction, 0, 9));
    end;

    procedure Hit(Location: Text)
    var
        R: Record "NB CM Row";
    begin
        if CommitAt <> Location then
            exit;
        if WriteFirst then begin
            R."No." := 'CW';
            R.Insert();
        end;
        Commit();
        Mark('Committed@' + Location);
    end;

    procedure Mark(Text: Text)
    begin
        if Trace <> '' then
            Trace += '|';
        Trace += Text;
    end;

    procedure GetTrace(): Text
    begin
        exit(Trace);
    end;

    procedure IsCloseAllowed(Source: Text): Boolean
    begin
        exit(StrPos(Allowed, ',' + Source + ',') > 0);
    end;

    var
        Trace: Text;
        Allowed: Text;
        CommitAt: Text;
        WriteFirst: Boolean;
}

page 69402 "NB CM Part A"
{
    PageType = ListPart;
    SourceTable = "NB CM Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        T: Codeunit "NB CM Trace";
    begin
        T.Add('A', CloseAction);
        T.Hit('PartAQ');
        exit(T.IsCloseAllowed('A'));
    end;

    trigger OnClosePage()
    var
        T: Codeunit "NB CM Trace";
    begin
        T.Mark('AC');
        T.Hit('PartAC');
    end;
}

page 69403 "NB CM Part B"
{
    PageType = ListPart;
    SourceTable = "NB CM Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        T: Codeunit "NB CM Trace";
    begin
        T.Add('B', CloseAction);
        T.Hit('PartBQ');
        exit(T.IsCloseAllowed('B'));
    end;

    trigger OnClosePage()
    var
        T: Codeunit "NB CM Trace";
    begin
        T.Mark('BC');
        T.Hit('PartBC');
    end;
}

page 69404 "NB CM Host"
{
    PageType = Card;
    layout { area(Content) { part(P1; "NB CM Part A") { ApplicationArea = All; } part(P2; "NB CM Part B") { ApplicationArea = All; } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        T: Codeunit "NB CM Trace";
    begin
        T.Add('Page', CloseAction);
        T.Hit('PageQ');
        exit(T.IsCloseAllowed('Page'));
    end;

    trigger OnClosePage()
    var
        T: Codeunit "NB CM Trace";
    begin
        T.Mark('PageC');
        T.Hit('PageC');
    end;
}


codeunit 69405 "NB CM Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('HErr')]
    procedure PartAQ_NoWrite_PageRefuses_VarPlain()
    var
        Row: Record "NB CM Row";
        P: Page "NB CM Host";
        Act: Action;
        Msg: Text;
    begin
        Row.DeleteAll();
        Commit();
        T.Reset('A,B', 'PartAQ', false);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace() + ';' + Format(Row.Get('PRE')) + ';' + Format(Row.Get('CW')) + ';' + Format(Row.Count());
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;B:None|A:None|Committed@PartAQ|Page:OK;No;No;0' then
            Error('got ' + Msg);
    end;

    [Test]
    [HandlerFunctions('HErr')]
    procedure PageQ_Write_PageRefuses_VarPlain()
    var
        Row: Record "NB CM Row";
        P: Page "NB CM Host";
        Act: Action;
        Msg: Text;
    begin
        Row.DeleteAll();
        Commit();
        T.Reset('A,B', 'PageQ', true);
        Row."No." := 'PRE';
        Row.Insert();
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace() + ';' + Format(Row.Get('PRE')) + ';' + Format(Row.Get('CW')) + ';' + Format(Row.Count());
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;B:None|A:None|Page:OK|Committed@PageQ;Yes;Yes;2' then
            Error('got ' + Msg);
    end;

    [Test]
    [HandlerFunctions('HErr')]
    procedure PartBQ_Write_AllAllow_StaticAct()
    var
        Row: Record "NB CM Row";
        P: Page "NB CM Host";
        Act: Action;
        Msg: Text;
    begin
        Row.DeleteAll();
        Commit();
        T.Reset('Page,A,B', 'PartBQ', true);
        Row."No." := 'PRE';
        Row.Insert();
        asserterror Act := Page.RunModal(Page::"NB CM Host");
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace() + ';' + Format(Row.Get('PRE')) + ';' + Format(Row.Get('CW')) + ';' + Format(Row.Count());
        if Msg <> 'Handler failure;Dialog;B:None|Committed@PartBQ|A:None|Page:LookupCancel|BC|AC|PageC;Yes;Yes;2' then
            Error('got ' + Msg);
    end;

    [Test]
    [HandlerFunctions('HErr')]
    procedure PageQ_Write_AllAllow_VarLookupStmt()
    var
        Row: Record "NB CM Row";
        P: Page "NB CM Host";
        Act: Action;
        Msg: Text;
    begin
        Row.DeleteAll();
        Commit();
        T.Reset('Page,A,B', 'PageQ', true);
        Row."No." := 'PRE';
        Row.Insert();
        P.LookupMode(true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace() + ';' + Format(Row.Get('PRE')) + ';' + Format(Row.Get('CW')) + ';' + Format(Row.Count());
        if Msg <> 'Handler failure;Dialog;B:None|A:None|Page:LookupCancel|Committed@PageQ|BC|AC|PageC;Yes;Yes;2' then
            Error('got ' + Msg);
    end;

    [Test]
    [HandlerFunctions('HErr')]
    procedure PartAC_Write_AllAllow_VarLookupAct()
    var
        Row: Record "NB CM Row";
        P: Page "NB CM Host";
        Act: Action;
        Msg: Text;
    begin
        Row.DeleteAll();
        Commit();
        T.Reset('Page,A,B', 'PartAC', true);
        Row."No." := 'PRE';
        Row.Insert();
        P.LookupMode(true);
        asserterror Act := P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace() + ';' + Format(Row.Get('PRE')) + ';' + Format(Row.Get('CW')) + ';' + Format(Row.Count());
        if Msg <> 'Handler failure;Dialog;B:None|A:None|Page:LookupCancel|BC|AC|Committed@PartAC|PageC;Yes;Yes;2' then
            Error('got ' + Msg);
    end;

    [Test]
    [HandlerFunctions('HErr')]
    procedure PageC_Write_PageRefuses_VarPlain()
    var
        Row: Record "NB CM Row";
        P: Page "NB CM Host";
        Act: Action;
        Msg: Text;
    begin
        Row.DeleteAll();
        Commit();
        T.Reset('A,B', 'PageC', true);
        Row."No." := 'PRE';
        Row.Insert();
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace() + ';' + Format(Row.Get('PRE')) + ';' + Format(Row.Get('CW')) + ';' + Format(Row.Count());
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;B:None|A:None|Page:OK;No;No;0' then
            Error('got ' + Msg);
    end;

    [Test]
    [HandlerFunctions('HErr')]
    procedure PartBQ_NoWrite_PartBRefuses_StaticStmt()
    var
        Row: Record "NB CM Row";
        P: Page "NB CM Host";
        Act: Action;
        Msg: Text;
    begin
        Row.DeleteAll();
        Commit();
        T.Reset('Page,A', 'PartBQ', false);
        asserterror Page.RunModal(Page::"NB CM Host");
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace() + ';' + Format(Row.Get('PRE')) + ';' + Format(Row.Get('CW')) + ';' + Format(Row.Count());
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;B:None|Committed@PartBQ;No;No;0' then
            Error('got ' + Msg);
    end;

    [Test]
    [HandlerFunctions('HErr')]
    procedure PartAQ_NoWrite_PartBRefuses_VarPlain()
    var
        Row: Record "NB CM Row";
        P: Page "NB CM Host";
        Act: Action;
        Msg: Text;
    begin
        Row.DeleteAll();
        Commit();
        T.Reset('Page,A', 'PartAQ', false);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace() + ';' + Format(Row.Get('PRE')) + ';' + Format(Row.Get('CW')) + ';' + Format(Row.Count());
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;B:None;No;No;0' then
            Error('got ' + Msg);
    end;

    [Test]
    [HandlerFunctions('HErr')]
    procedure PartAC_Write_AllAllow_VarPlain()
    var
        Row: Record "NB CM Row";
        P: Page "NB CM Host";
        Act: Action;
        Msg: Text;
    begin
        Row.DeleteAll();
        Commit();
        T.Reset('Page,A,B', 'PartAC', true);
        Row."No." := 'PRE';
        Row.Insert();
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace() + ';' + Format(Row.Get('PRE')) + ';' + Format(Row.Get('CW')) + ';' + Format(Row.Count());
        if Msg <> 'Handler failure;Dialog;B:None|A:None|Page:OK|BC|AC|Committed@PartAC|PageC;Yes;Yes;2' then
            Error('got ' + Msg);
    end;

    [Test]
    [HandlerFunctions('HErr')]
    procedure PageC_NoWrite_AllAllow_StaticAct()
    var
        Row: Record "NB CM Row";
        P: Page "NB CM Host";
        Act: Action;
        Msg: Text;
    begin
        Row.DeleteAll();
        Commit();
        T.Reset('Page,A,B', 'PageC', false);
        asserterror Act := Page.RunModal(Page::"NB CM Host");
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace() + ';' + Format(Row.Get('PRE')) + ';' + Format(Row.Get('CW')) + ';' + Format(Row.Count());
        if Msg <> 'Handler failure;Dialog;B:None|A:None|Page:LookupCancel|BC|AC|PageC|Committed@PageC;No;No;0' then
            Error('got ' + Msg);
    end;

    [ModalPageHandler]
    procedure HErr(var Modal: TestPage "NB CM Host")
    begin
        Error('Handler failure');
    end;

    var
        T: Codeunit "NB CM Trace";
}
