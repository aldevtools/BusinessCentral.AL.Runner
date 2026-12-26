// What an OnInit that only marks or sets the key leaves of a handed filter's text, and a temporary handed record
// (BC 28.5, corpus PR 2568).
table 50895 "NB SQJ Tmp"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Tag; Code[10]) { }
        field(3; Flag; Boolean) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(K2; Tag) { }
    }
}

page 50895 "NB SQJ Tmp List"
{
    PageType = List;
    SourceTable = "NB SQJ Tmp";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Tag; Rec.Tag) { }
                field(Flag; Rec.Flag) { }
            }
        }
    }

    trigger OnInit()
    var
        Cfg: Record "NB SQJ Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        case Cfg.Form of
            'RESET':
                Rec.Reset();
            'SETRANGE':
                Rec.SetRange(Tag, 'B', 'C');
            'KEY', 'TKEY':
                Rec.SetCurrentKey(Tag);
            'ASC':
                Rec.Ascending(false);
            'MARK':
                Rec.Mark(true);
            'ONLY':
                Rec.MarkedOnly(true);
        end;
    end;

    trigger OnOpenPage()
    var
        Cfg: Record "NB SQJ Cfg";
        Log: Codeunit "NB SQJ Log";
        Group: Integer;
        Group2: Text;
        Only: Boolean;
        Total: Integer;
        Marked: Integer;
    begin
        if Cfg.Get('') then
            if CopyStr(Cfg.Form, 1, 1) = 'T' then
                Rec.SetRange(Flag, true);
        Group := Rec.FilterGroup();
        Rec.FilterGroup(2);
        Group2 := Rec.GetFilter(Tag);
        Rec.FilterGroup(Group);
        Only := Rec.MarkedOnly();
        Total := Rec.Count();
        Rec.MarkedOnly(true);
        Marked := Rec.Count();
        Rec.MarkedOnly(Only);
        Log.Add(StrSubstNo('g%1 flag=%2 tag=%3 g2=%4 mo=%5', Group, Rec.GetFilter(Flag), Rec.GetFilter(Tag), Group2, Only));
        Log.Add(StrSubstNo('key=%1 asc=%2 n=%3 m=%4 temp=%5', Rec.CurrentKey(), Rec.Ascending(), Total, Marked, Rec.IsTemporary()));
    end;
}

codeunit 50895 "NB SQJ Tmp Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    local procedure Fill(var Row: Record "NB SQJ Tmp"; Base: Integer)
    var
        I: Integer;
    begin
        for I := 1 to 4 do begin
            Row.Init();
            Row."No." := Base + I;
            Row.Tag := CopyStr('DCBA', I, 1);
            Row.Flag := I in [1, 3];
            Row.Insert();
        end;
    end;

    local procedure Hand(var Row: Record "NB SQJ Tmp"; Handed: Text; Base: Integer)
    begin
        case Handed of
            'DBF', 'TF':
                Row.SetRange(Flag, true);
            'TG2':
                begin
                    Row.FilterGroup(2);
                    Row.SetRange(Tag, 'B', 'C');
                    Row.FilterGroup(0);
                end;
            'TMO':
                begin
                    Row.Get(Base + 2);
                    Row.Mark(true);
                    Row.MarkedOnly(true);
                end;
        end;
    end;

    // BC 28.5: what OnInit did changes nothing, so the expected text depends on the handed record alone.
    local procedure Expected(Handed: Text): Text
    begin
        case Handed of
            'DBF', 'DB':
                exit('g0 flag=Yes tag= g2= mo=No;key=No. asc=Yes n=2 m=0 temp=No;gf=1 first=1;');
            'TF':
                exit('g0 flag=Yes tag= g2= mo=No;key=No. asc=Yes n=2 m=0 temp=Yes;gf=1 first=11;');
            'TG2':
                exit('g0 flag= tag= g2=B..C mo=No;key=No. asc=Yes n=2 m=0 temp=Yes;gf= first=12;');
            'TMO':
                exit('g0 flag= tag= g2= mo=Yes;key=No. asc=Yes n=1 m=1 temp=Yes;gf= first=12;');
        end;
    end;

    local procedure Go(Route: Text; Handed: Text; Init: Code[20])
    var
        Cfg: Record "NB SQJ Cfg";
        Db: Record "NB SQJ Tmp";
        Temp: Record "NB SQJ Tmp" temporary;
        P: TestPage "NB SQJ Tmp List";
    begin
        Np.Discard();
        Db.DeleteAll();
        Fill(Db, 0);
        Fill(Temp, 10);
        Cfg.DeleteAll();
        Cfg.Form := Init;
        Cfg.Insert();
        Commit();
        Log.Take();
        if CopyStr(Handed, 1, 1) = 'T' then
            Hand(Temp, Handed, 10)
        else
            Hand(Db, Handed, 0);
        case Route of
            'OPEN':
                begin
                    P.OpenView();
                    Read(P);
                    P.Close();
                end;
            'TRAP':
                begin
                    P.Trap();
                    if Handed = 'DBF' then
                        Page.Run(Page::"NB SQJ Tmp List", Db)
                    else
                        Page.Run(Page::"NB SQJ Tmp List", Temp);
                    Read(P);
                    P.Close();
                end;
            'HANDLER':
                if Handed = 'DBF' then
                    Page.Run(Page::"NB SQJ Tmp List", Db)
                else
                    Page.Run(Page::"NB SQJ Tmp List", Temp);
            'MODAL':
                if Handed = 'DBF' then
                    Page.RunModal(Page::"NB SQJ Tmp List", Db)
                else
                    Page.RunModal(Page::"NB SQJ Tmp List", Temp);
        end;
        Np.Observe('at', Log.Take());
        Np.Expect('at', Expected(Handed));
        Np.Verify();
    end;

    local procedure Read(var P: TestPage "NB SQJ Tmp List")
    var
        First: Text;
    begin
        if P.First() then
            First := P."No.".Value();
        Log.Add(StrSubstNo('gf=%1 first=%2', P.Filter.GetFilter(Flag), First));
    end;

    [PageHandler]
    procedure TmpPage(var P: TestPage "NB SQJ Tmp List")
    begin
        Read(P);
    end;

    [ModalPageHandler]
    procedure TmpModal(var P: TestPage "NB SQJ Tmp List")
    begin
        Read(P);
    end;

    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_dbf_none() begin Go('MODAL', 'DBF', 'NONE'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_dbf_mark() begin Go('MODAL', 'DBF', 'MARK'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_dbf_key() begin Go('MODAL', 'DBF', 'KEY'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_dbf_asc() begin Go('MODAL', 'DBF', 'ASC'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_dbf_only() begin Go('MODAL', 'DBF', 'ONLY'); end;
    [Test] procedure SQJ_tmp_trap_dbf_none() begin Go('TRAP', 'DBF', 'NONE'); end;
    [Test] procedure SQJ_tmp_trap_dbf_mark() begin Go('TRAP', 'DBF', 'MARK'); end;
    [Test] procedure SQJ_tmp_trap_dbf_key() begin Go('TRAP', 'DBF', 'KEY'); end;
    [Test] procedure SQJ_tmp_trap_dbf_asc() begin Go('TRAP', 'DBF', 'ASC'); end;
    [Test] procedure SQJ_tmp_trap_dbf_only() begin Go('TRAP', 'DBF', 'ONLY'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_dbf_none() begin Go('HANDLER', 'DBF', 'NONE'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_dbf_mark() begin Go('HANDLER', 'DBF', 'MARK'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_dbf_key() begin Go('HANDLER', 'DBF', 'KEY'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_dbf_asc() begin Go('HANDLER', 'DBF', 'ASC'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_dbf_only() begin Go('HANDLER', 'DBF', 'ONLY'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_dbf_setrange() begin Go('MODAL', 'DBF', 'SETRANGE'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_dbf_reset() begin Go('MODAL', 'DBF', 'RESET'); end;
    [Test] procedure SQJ_tmp_trap_dbf_setrange() begin Go('TRAP', 'DBF', 'SETRANGE'); end;
    [Test] procedure SQJ_tmp_trap_dbf_reset() begin Go('TRAP', 'DBF', 'RESET'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_dbf_setrange() begin Go('HANDLER', 'DBF', 'SETRANGE'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_dbf_reset() begin Go('HANDLER', 'DBF', 'RESET'); end;
    [Test] procedure SQJ_tmp_open_db_tnone() begin Go('OPEN', 'DB', 'TNONE'); end;
    [Test] procedure SQJ_tmp_open_db_tkey() begin Go('OPEN', 'DB', 'TKEY'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_tf_none() begin Go('MODAL', 'TF', 'NONE'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_tf_setrange() begin Go('MODAL', 'TF', 'SETRANGE'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_tf_reset() begin Go('MODAL', 'TF', 'RESET'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_tf_key() begin Go('MODAL', 'TF', 'KEY'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_tf_mark() begin Go('MODAL', 'TF', 'MARK'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_tg2_none() begin Go('MODAL', 'TG2', 'NONE'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_tg2_setrange() begin Go('MODAL', 'TG2', 'SETRANGE'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_tg2_reset() begin Go('MODAL', 'TG2', 'RESET'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_tg2_key() begin Go('MODAL', 'TG2', 'KEY'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_tg2_mark() begin Go('MODAL', 'TG2', 'MARK'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_tmo_none() begin Go('MODAL', 'TMO', 'NONE'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_tmo_setrange() begin Go('MODAL', 'TMO', 'SETRANGE'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_tmo_reset() begin Go('MODAL', 'TMO', 'RESET'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_tmo_key() begin Go('MODAL', 'TMO', 'KEY'); end;
    [Test] [HandlerFunctions('TmpModal')] procedure SQJ_tmp_modal_tmo_mark() begin Go('MODAL', 'TMO', 'MARK'); end;
    [Test] procedure SQJ_tmp_trap_tf_none() begin Go('TRAP', 'TF', 'NONE'); end;
    [Test] procedure SQJ_tmp_trap_tf_setrange() begin Go('TRAP', 'TF', 'SETRANGE'); end;
    [Test] procedure SQJ_tmp_trap_tf_reset() begin Go('TRAP', 'TF', 'RESET'); end;
    [Test] procedure SQJ_tmp_trap_tf_key() begin Go('TRAP', 'TF', 'KEY'); end;
    [Test] procedure SQJ_tmp_trap_tf_mark() begin Go('TRAP', 'TF', 'MARK'); end;
    [Test] procedure SQJ_tmp_trap_tg2_none() begin Go('TRAP', 'TG2', 'NONE'); end;
    [Test] procedure SQJ_tmp_trap_tg2_setrange() begin Go('TRAP', 'TG2', 'SETRANGE'); end;
    [Test] procedure SQJ_tmp_trap_tg2_reset() begin Go('TRAP', 'TG2', 'RESET'); end;
    [Test] procedure SQJ_tmp_trap_tg2_key() begin Go('TRAP', 'TG2', 'KEY'); end;
    [Test] procedure SQJ_tmp_trap_tg2_mark() begin Go('TRAP', 'TG2', 'MARK'); end;
    [Test] procedure SQJ_tmp_trap_tmo_none() begin Go('TRAP', 'TMO', 'NONE'); end;
    [Test] procedure SQJ_tmp_trap_tmo_setrange() begin Go('TRAP', 'TMO', 'SETRANGE'); end;
    [Test] procedure SQJ_tmp_trap_tmo_reset() begin Go('TRAP', 'TMO', 'RESET'); end;
    [Test] procedure SQJ_tmp_trap_tmo_key() begin Go('TRAP', 'TMO', 'KEY'); end;
    [Test] procedure SQJ_tmp_trap_tmo_mark() begin Go('TRAP', 'TMO', 'MARK'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_tf_none() begin Go('HANDLER', 'TF', 'NONE'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_tf_setrange() begin Go('HANDLER', 'TF', 'SETRANGE'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_tf_reset() begin Go('HANDLER', 'TF', 'RESET'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_tf_key() begin Go('HANDLER', 'TF', 'KEY'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_tf_mark() begin Go('HANDLER', 'TF', 'MARK'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_tg2_none() begin Go('HANDLER', 'TG2', 'NONE'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_tg2_setrange() begin Go('HANDLER', 'TG2', 'SETRANGE'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_tg2_reset() begin Go('HANDLER', 'TG2', 'RESET'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_tg2_key() begin Go('HANDLER', 'TG2', 'KEY'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_tg2_mark() begin Go('HANDLER', 'TG2', 'MARK'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_tmo_none() begin Go('HANDLER', 'TMO', 'NONE'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_tmo_setrange() begin Go('HANDLER', 'TMO', 'SETRANGE'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_tmo_reset() begin Go('HANDLER', 'TMO', 'RESET'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_tmo_key() begin Go('HANDLER', 'TMO', 'KEY'); end;
    [Test] [HandlerFunctions('TmpPage')] procedure SQJ_tmp_handler_tmo_mark() begin Go('HANDLER', 'TMO', 'MARK'); end;
}
