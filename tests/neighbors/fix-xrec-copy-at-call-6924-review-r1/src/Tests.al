codeunit 52754 "RVP Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "RVP Log";
        SLog: Codeunit "RVS Log";

    local procedure Fresh()
    var
        R: Record "RVP Row";
        P: Record "RVP Plain";
    begin
        R.DeleteAll();
        P.DeleteAll();
    end;

    local procedure Check(Exp: Text)
    begin
        if Log.Get() <> Exp then
            Error('%1', Log.Get());
    end;

    local procedure InsertWith(Mode: Text)
    var
        R: Record "RVP Row";
    begin
        Fresh();
        Log.Reset(Mode, true);
        R.Init();
        R.K := 'A';
        R.V := 'buf';
        R.Insert(true);
        Check('S.BI rp=buf;S.AI rp=buf;');
    end;

    local procedure DeleteWith(Mode: Text)
    var
        R: Record "RVP Row";
    begin
        Fresh();
        Log.Reset('', false);
        R.Init();
        R.K := 'A';
        R.V := 'sto';
        R.Insert();
        R.V := 'buf';
        Log.Reset(Mode, true);
        R.Delete(true);
        Check('S.BD rp=buf;S.AD rp=buf;');
    end;

    local procedure ModifyIn(Mode: Text; Subs: Boolean)
    var
        R: Record "RVP Row";
    begin
        Fresh();
        Log.Reset('', false);
        R.Init();
        R.K := 'A';
        R.V := 'sto';
        R.Insert();
        R.V := 'buf';
        Log.Reset(Mode, Subs);
        R.Modify(true);
        Error('%1', Log.Get());
    end;

    // H1: the subscribers of the call's own Insert and Delete events read Rec.ReadXRec(), directly or through a procedure
    // of their codeunit (corpus XRecInsDelTests.al Subscribers_*): the record at the call.
    [Test]
    procedure Sub_Insert_Direct()
    begin
        InsertWith('direct');
    end;

    [Test]
    procedure Sub_Insert_ViaProc()
    begin
        InsertWith('viaproc');
    end;

    [Test]
    procedure Sub_Delete_Direct()
    begin
        DeleteWith('direct');
    end;

    [Test]
    procedure Sub_Delete_ViaProc()
    begin
        DeleteWith('viaproc');
    end;

    // H1 neighbor: an OnBeforeModifyEvent subscriber keeps main's answer.
    [Test]
    procedure Sub_Modify_Direct()
    begin
        ModifyIn('direct', true);
    end;

    // H2: Insert(true) on a table without extensions, with an OnBeforeInsertEvent subscriber: main's clean answer.
    [Test]
    procedure Plain_Insert_Subscriber()
    var
        P: Record "RVP Plain";
    begin
        Fresh();
        Log.Reset('', true);
        P.Init();
        P.K := 'A';
        P.V := 'buf';
        P.Insert(true);
        Check('S.BI rp=;T.I x=buf;');
    end;

    // H4: OnModify -> Rec.ProcA() -> Rec.ReadXRec(): main's answer.
    [Test]
    procedure Mod_ProcChain()
    begin
        ModifyIn('procchain', false);
    end;

    // M1: the readers of xRec's filters after Rec.SetRange in OnModify.
    [Test]
    procedure Mod_GetFiltersOfX()
    begin
        ModifyIn('getfilters', false);
    end;

    [Test]
    procedure Mod_CopyFiltersOfX()
    begin
        ModifyIn('copyfilters', false);
    end;

    [Test]
    procedure Mod_ByValueCopyFilters()
    begin
        ModifyIn('byvalfilters', false);
    end;

    [Test]
    procedure Mod_RecRefFiltersOfX()
    begin
        ModifyIn('recreffilters', false);
    end;

    // H5: an act outside the measured ones between two Rec.SetRange calls: xRec's filters are main's.
    [Test]
    procedure Mod_SetCurrentKeyBetweenRanges()
    begin
        ModifyIn('setcurrentkey', false);
    end;

    [Test]
    procedure Mod_ResetBetweenRanges()
    begin
        ModifyIn('reset', false);
    end;

    [Test]
    procedure Mod_FilterGroupBetweenRanges()
    begin
        ModifyIn('filtergroup', false);
    end;

    [Test]
    procedure Mod_SetFilterBetweenRanges()
    begin
        ModifyIn('setfilter', false);
    end;

    [Test]
    procedure Mod_CopyFiltersBetweenRanges()
    begin
        ModifyIn('copyfiltersin', false);
    end;

    // H3: Modify of Rec in the insert triggers before the write, by the source of Rec's buffer and the frame.
    local procedure InsertAfter(Mode: Text; Prep: Text)
    var
        R: Record "RVS Row";
        O: Record "RVS Row";
    begin
        R.DeleteAll();
        SLog.SetMode('');
        O.K := 'OLD';
        O.Insert();
        case Prep of
            'insert':
                begin
                    R.K := 'OLD2';
                    R.Insert();
                end;
            'getmodify':
                begin
                    R.Get('OLD');
                    R.V := 'm';
                    R.Modify();
                end;
            'get':
                R.Get('OLD');
            'rename':
                begin
                    R.K := 'OLD2';
                    R.Insert();
                    R.Rename('OLD3');
                end;
        end;
        R.Init();
        R.K := 'NEW';
        SLog.SetMode(Mode);
        R.Insert(true);
    end;

    [Test]
    procedure SysId_TableOnInsert_AfterOwnInsert()
    begin
        InsertAfter('trig', 'insert');
    end;

    [Test]
    procedure SysId_ExtOnBeforeInsert_AfterOwnInsert()
    begin
        InsertAfter('ext', 'insert');
    end;

    [Test]
    procedure SysId_TableOnInsert_AfterGet()
    begin
        InsertAfter('trig', 'get');
    end;

    [Test]
    procedure SysId_TableOnInsert_AfterGetModify()
    begin
        InsertAfter('trig', 'getmodify');
    end;

    [Test]
    procedure SysId_TableOnInsert_AfterOwnRename()
    begin
        InsertAfter('trig', 'rename');
    end;

    [Test]
    procedure SysId_TableOnInsertModifyTrue_AfterGet()
    begin
        InsertAfter('trigtrue', 'get');
    end;

    [Test]
    procedure SysId_ExtOnBeforeInsert_AfterGet()
    begin
        InsertAfter('ext', 'get');
    end;

    [Test]
    procedure SysId_Subscriber_AfterOwnInsert()
    begin
        InsertAfter('sub', 'insert');
    end;
}
