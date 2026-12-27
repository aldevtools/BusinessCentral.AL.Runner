codeunit 70032 "WB7 Rename Cascade Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        LogMgt: Codeunit "WB7 Log Mgt";

    local procedure Initialize()
    var
        Company: Record Company;
    begin
        if not Company.Get(LogMgt.OtherCompany()) then begin
            Company.Init();
            Company.Name := LogMgt.OtherCompany();
            Company.Insert();
            Commit();
        end;
        Clear_(CompanyName());
        Clear_(LogMgt.OtherCompany());
        Commit();
    end;

    local procedure Clear_(C: Text)
    var
        P: Record "WB7 Parent";
        PS: Record "WB7 Parent Shared";
        Ch: Record "WB7 Child";
        CK: Record "WB7 Child Key";
        CA: Record "WB7 Child Arms";
        CS: Record "WB7 Child Shared";
        SC: Record "WB7 SChild";
        SS: Record "WB7 SChild Shared";
        SK: Record "WB7 SChild Key";
        CSK: Record "WB7 Child Shared Key";
        Lg: Record "WB7 Log";
        Side: Record "WB7 Side";
        L: Record "Record Link";
    begin
        P.ChangeCompany(C);
        P.DeleteAll();
        Ch.ChangeCompany(C);
        Ch.DeleteAll();
        CK.ChangeCompany(C);
        CK.DeleteAll();
        CA.ChangeCompany(C);
        CA.DeleteAll();
        SC.ChangeCompany(C);
        SC.DeleteAll();
        Side.ChangeCompany(C);
        Side.DeleteAll();
        SK.ChangeCompany(C);
        SK.DeleteAll();
        CSK.DeleteAll();
        PS.DeleteAll();
        CS.DeleteAll();
        SS.DeleteAll();
        Lg.DeleteAll();
        L.SetFilter(URL1, 'wb7:*');
        L.DeleteAll();
    end;

    local procedure Parent(C: Text; No: Code[20]; Name: Text[30])
    var
        P: Record "WB7 Parent";
    begin
        P.ChangeCompany(C);
        P.Init();
        P."No." := No;
        P.Name := Name;
        P.Kind := 1;
        P.Insert();
    end;

    local procedure Parents(Name: Text[30])
    begin
        Parent(CompanyName(), 'A', Name);
        Parent(LogMgt.OtherCompany(), 'A', Name);
    end;

    // the per-company child rows of one company, all refer to 'A'
    local procedure Children(C: Text)
    var
        Ch: Record "WB7 Child";
        CK: Record "WB7 Child Key";
        CA: Record "WB7 Child Arms";
    begin
        Ch.ChangeCompany(C);
        Ch.E := 1;
        Ch.Ref := 'A';
        Ch.Insert();
        Ch.E := 2;
        Ch.Insert();
        CK.ChangeCompany(C);
        CK.Ref := 'A';
        CK.Line := 1;
        CK.Insert();
        CA.ChangeCompany(C);
        CA.E := 1;
        CA.Type := 1;
        CA.NoVal := 'A';
        CA.CondRef := 'A';
        CA.WhereRef := 'A';
        CA.WhereNot := 'A';
        CA.Insert();
        CA.E := 2;
        CA.Type := 0;
        CA.Insert();
    end;

    local procedure SharedChild()
    var
        CS: Record "WB7 Child Shared";
    begin
        CS.E := 1;
        CS.Ref := 'A';
        CS.Insert();
    end;

    local procedure Fill(Where: Text)
    begin
        if Where in ['home', 'both'] then
            Children(CompanyName());
        if Where in ['other', 'both'] then
            Children(LogMgt.OtherCompany());
        SharedChild();
    end;

    local procedure Rows(C: Text) T: Text
    var
        P: Record "WB7 Parent";
        Ch: Record "WB7 Child";
        CK: Record "WB7 Child Key";
        CA: Record "WB7 Child Arms";
    begin
        P.ChangeCompany(C);
        Ch.ChangeCompany(C);
        CK.ChangeCompany(C);
        CA.ChangeCompany(C);
        T := 'p=';
        if P.FindSet() then
            repeat
                T += P."No.";
            until P.Next() = 0;
        T += ' ch=';
        if Ch.FindSet() then
            repeat
                T += Ch.Ref;
            until Ch.Next() = 0;
        T += ' ck=';
        if CK.FindSet() then
            repeat
                T += CK.Ref;
            until CK.Next() = 0;
        T += ' arms=';
        if CA.FindSet() then
            repeat
                T += CA.NoVal + CA.CondRef + CA.WhereRef + CA.WhereNot + ';';
            until CA.Next() = 0;
    end;

    local procedure Snapshot()
    var
        CS: Record "WB7 Child Shared";
        T: Text;
    begin
        Observer.Observe('home', Rows(CompanyName()));
        Observer.Observe('other', Rows(LogMgt.OtherCompany()));
        if CS.FindSet() then
            repeat
                T += CS.Ref;
            until CS.Next() = 0;
        Observer.Observe('shared child', T);
    end;

    // route: cc = ChangeCompany(other), rr = RecordRef.Open(.., other), own = ChangeCompany(session company)
    local procedure DoRename(Route: Text; NewNo: Code[20]) Done: Boolean
    var
        P: Record "WB7 Parent";
        R: RecordRef;
        K: FieldRef;
    begin
        case Route of
            'cc':
                begin
                    P.ChangeCompany(LogMgt.OtherCompany());
                    P.Get('A');
                    Done := P.Rename(NewNo);
                end;
            'own':
                begin
                    P.ChangeCompany(CompanyName());
                    P.Get('A');
                    Done := P.Rename(NewNo);
                end;
            'rr':
                begin
                    R.Open(Database::"WB7 Parent", false, LogMgt.OtherCompany());
                    K := R.Field(1);
                    K.SetRange('A');
                    R.FindFirst();
                    Done := R.Rename(NewNo);
                end;
        end;
    end;

    local procedure Cascade(Route: Text; Where: Text)
    begin
        Initialize();
        Parents('');
        Fill(Where);
        Commit();
        Observer.Observe('ok', Format(DoRename(Route, 'B'), 0, 9));
        Snapshot();
        Observer.Finish();
    end;

    local procedure TriggerShape(Route: Text; Shape: Text[30])
    begin
        Initialize();
        Parents(Shape);
        Fill('both');
        Commit();
        Observer.Observe('ok', Format(DoRename(Route, 'B'), 0, 9));
        Snapshot();
        Observer.Finish();
    end;

    // These run first: main refuses a later test, and every test after it would differ only by that taint.
    [Test]
    procedure Cascade_OwnCompany_ChildrenOther()
    begin
        Cascade('own', 'other');
    end;

    [Test]
    procedure Cascade_OwnCompany_ChildrenHome()
    begin
        Cascade('own', 'home');
    end;

    [Test]
    procedure Cascade_OwnCompany_ChildrenBoth()
    begin
        Cascade('own', 'both');
    end;

    [Test]
    procedure ExtOnAfterRename_Stored_OwnCompany()
    begin
        ExtAfter('own');
    end;

    [Test]
    procedure TargetExists_OwnCompany()
    begin
        Blocked('own', true);
    end;

    [Test]
    procedure Triggers_OwnCompany()
    begin
        Triggers('own');
    end;

    [Test]
    procedure Error_OnAfterEvent_OwnCompany()
    begin
        Failing('own', 'ERRA');
    end;

    [Test]
    procedure Links_ParentAndChild_OwnCompany()
    begin
        Links('own');
    end;

    [Test]
    procedure ChildRowLinks_OwnCompany()
    begin
        ChildLinks('own');
    end;

    [Test]
    procedure ExtTrigger_RewritesChildren_OwnCompany()
    begin
        TriggerShape('own', 'EWR');
    end;

    [Test]
    procedure ExtTrigger_DeletesChildren_OwnCompany()
    begin
        TriggerShape('own', 'EDE');
    end;

    [Test]
    procedure ExtTrigger_RenamesAgain_OwnCompany()
    begin
        TriggerShape('own', 'ERN');
    end;

    [Test]
    procedure ExtTrigger_ModifiesRec_OwnCompany()
    begin
        TriggerShape('own', 'EMO');
    end;

    [Test]
    procedure ExtTrigger_RaisesOnFound_OwnCompany()
    begin
        TriggerShape('own', 'EFI');
    end;

    [Test]
    procedure SharedParent_Plain_ChildrenHome()
    begin
        SharedParent('plain', 'home');
    end;

    [Test]
    procedure Error_OnBeforeEvent_ChangeCompany()
    begin
        Failing('cc', 'ERRB');
    end;

    [Test]
    procedure Error_OnRename_ChangeCompany()
    begin
        Failing('cc', 'ERRT');
    end;

    [Test]
    procedure TargetExists_ChangeCompany()
    begin
        Blocked('cc', true);
    end;

    [Test]
    procedure TargetExists_RecordRefOpen()
    begin
        Blocked('rr', true);
    end;

    [Test]
    procedure NoRowInOther_ChangeCompany()
    var
        P: Record "WB7 Parent";
    begin
        Initialize();
        Parent(CompanyName(), 'A', '');
        Fill('both');
        Commit();
        P.Get('A');
        P.ChangeCompany(LogMgt.OtherCompany());
        asserterror P.Rename('B');
        Observer.Observe('error', GetLastErrorText());
        Observer.Observe('code', GetLastErrorCode());
        Snapshot();
        Observer.Finish();
    end;

    [Test]
    procedure Cascade_ChangeCompany_ChildrenOther()
    begin
        Cascade('cc', 'other');
    end;

    [Test]
    procedure Cascade_ChangeCompany_ChildrenHome()
    begin
        Cascade('cc', 'home');
    end;

    [Test]
    procedure Cascade_ChangeCompany_ChildrenBoth()
    begin
        Cascade('cc', 'both');
    end;

    [Test]
    procedure Cascade_RecordRefOpen_ChildrenOther()
    begin
        Cascade('rr', 'other');
    end;

    [Test]
    procedure Cascade_RecordRefOpen_ChildrenHome()
    begin
        Cascade('rr', 'home');
    end;

    [Test]
    procedure Cascade_RecordRefOpen_ChildrenBoth()
    begin
        Cascade('rr', 'both');
    end;

    local procedure SharedRows(C: Text) T: Text
    var
        SC: Record "WB7 SChild";
    begin
        SC.ChangeCompany(C);
        if SC.FindSet() then
            repeat
                T += SC.Ref;
            until SC.Next() = 0;
    end;

    local procedure SharedParent(Route: Text; Where: Text)
    var
        PS: Record "WB7 Parent Shared";
        SC: Record "WB7 SChild";
        SS: Record "WB7 SChild Shared";
        R: RecordRef;
        K: FieldRef;
        T: Text;
        C: Text;
    begin
        Initialize();
        PS."No." := 'A';
        PS.Insert();
        foreach C in Companies(Where) do begin
            SC.ChangeCompany(C);
            SC.E := 1;
            SC.Ref := 'A';
            SC.Insert();
        end;
        SS.E := 1;
        SS.Ref := 'A';
        SS.Insert();
        Commit();
        case Route of
            'cc':
                begin
                    Clear(PS);
                    PS.ChangeCompany(LogMgt.OtherCompany());
                    PS.Get('A');
                    PS.Rename('B');
                end;
            'plain':
                begin
                    PS.Get('A');
                    PS.Rename('B');
                end;
            'rr':
                begin
                    R.Open(Database::"WB7 Parent Shared", false, LogMgt.OtherCompany());
                    K := R.Field(1);
                    K.SetRange('A');
                    R.FindFirst();
                    R.Rename('B');
                end;
        end;
        Observer.Observe('home', SharedRows(CompanyName()));
        Observer.Observe('other', SharedRows(LogMgt.OtherCompany()));
        SS.FindFirst();
        Observer.Observe('shared child', SS.Ref);
        Observer.Finish();
    end;

    local procedure Companies(Where: Text) L: List of [Text]
    begin
        if Where in ['home', 'both'] then
            L.Add(CompanyName());
        if Where in ['other', 'both'] then
            L.Add(LogMgt.OtherCompany());
    end;

    [Test]
    procedure SharedParent_ChangeCompany_ChildrenBoth()
    begin
        SharedParent('cc', 'both');
    end;

    [Test]
    procedure SharedParent_ChangeCompany_ChildrenHome()
    begin
        SharedParent('cc', 'home');
    end;

    [Test]
    procedure SharedParent_ChangeCompany_ChildrenOther()
    begin
        SharedParent('cc', 'other');
    end;

    [Test]
    procedure SharedParent_Plain_ChildrenBoth()
    begin
        SharedParent('plain', 'both');
    end;

    [Test]
    procedure SharedParent_Plain_ChildrenOther()
    begin
        SharedParent('plain', 'other');
    end;

    [Test]
    procedure SharedParent_RecordRefOpen_ChildrenBoth()
    begin
        SharedParent('rr', 'both');
    end;

    local procedure LogText()
    var
        Lg: Record "WB7 Log";
        Side: Record "WB7 Side";
        SideX: Record "WB7 Side";
        i: Integer;
    begin
        if Lg.FindSet() then
            repeat
                i += 1;
                Observer.Observe('log' + Format(i), Lg.T);
            until Lg.Next() = 0;
        SideX.ChangeCompany(LogMgt.OtherCompany());
        Observer.Observe('side rows home/other', Format(Side.Count()) + '/' + Format(SideX.Count()));
    end;

    local procedure Triggers(Route: Text)
    begin
        Initialize();
        Parents('');
        Fill('both');
        Commit();
        DoRename(Route, 'B');
        LogText();
        Snapshot();
        Observer.Finish();
    end;

    [Test]
    procedure Triggers_ChangeCompany()
    begin
        Triggers('cc');
    end;

    [Test]
    procedure Triggers_RecordRefOpen()
    begin
        Triggers('rr');
    end;

    [Test]
    procedure Triggers_SharedParent_ChangeCompany()
    var
        PS: Record "WB7 Parent Shared";
    begin
        Initialize();
        PS."No." := 'A';
        PS.Insert();
        Commit();
        PS.ChangeCompany(LogMgt.OtherCompany());
        PS.Rename('B');
        LogText();
        Observer.Finish();
    end;

    local procedure Failing(Route: Text; Stage: Text[30])
    var
        Lg: Record "WB7 Log";
        Side: Record "WB7 Side";
        SideX: Record "WB7 Side";
    begin
        Initialize();
        Parents(Stage);
        Fill('both');
        Commit();
        asserterror DoRename(Route, 'B');
        Observer.Observe('error', GetLastErrorText());
        Observer.Observe('log rows', Format(Lg.Count()));
        SideX.ChangeCompany(LogMgt.OtherCompany());
        Observer.Observe('side rows home/other', Format(Side.Count()) + '/' + Format(SideX.Count()));
        Snapshot();
        Observer.Finish();
    end;

    [Test]
    procedure Error_ExtOnAfterRename_ChangeCompany()
    begin
        Failing('cc', 'ERRX');
    end;

    [Test]
    procedure Error_OnAfterEvent_ChangeCompany()
    begin
        Failing('cc', 'ERRA');
    end;

    [Test]
    procedure Error_OnAfterEvent_RecordRefOpen()
    begin
        Failing('rr', 'ERRA');
    end;

    local procedure Blocked(Route: Text; TargetExists: Boolean)
    var
        Done: Boolean;
    begin
        Initialize();
        Parent(CompanyName(), 'A', '');
        if TargetExists then begin
            Parent(LogMgt.OtherCompany(), 'A', '');
            if Route = 'own' then
                Parent(CompanyName(), 'B', '')
            else
                Parent(LogMgt.OtherCompany(), 'B', '');
        end;
        Fill('both');
        Commit();
        asserterror Done := DoRename(Route, 'B');
        Observer.Observe('error', GetLastErrorText());
        Observer.Observe('code', GetLastErrorCode());
        Snapshot();
        Observer.Finish();
    end;

    [Test]
    procedure TargetExistsHomeOnly_ChangeCompany()
    begin
        Initialize();
        Parents('');
        Parent(CompanyName(), 'B', '');
        Fill('both');
        Commit();
        Observer.Observe('ok', Format(DoRename('cc', 'B'), 0, 9));
        Snapshot();
        Observer.Finish();
    end;

    local procedure Link(RecId: RecordId; Tag: Text; C: Text)
    var
        L: Record "Record Link";
    begin
        L.Init();
        L."Record ID" := RecId;
        L.URL1 := 'wb7:' + Tag;
        L.Company := CopyStr(C, 1, 30);
        L.Insert(true);
    end;

    local procedure LinksSnapshot()
    var
        L: Record "Record Link";
        T: Text;
        Rid: Text;
    begin
        L.SetFilter(URL1, 'wb7:*');
        if L.FindSet() then
            repeat
                Rid := Format(L."Record ID");
                Rid := CopyStr(Rid, StrPos(Rid, ':') + 1);
                T += CopyStr(L.URL1, 5) + '@' + Rid + '/' + LogMgt.Co(L.Company) + ' ';
            until L.Next() = 0;
        Observer.Observe('links', T);
    end;

    local procedure Links(Route: Text)
    var
        P: Record "WB7 Parent";
        CK: Record "WB7 Child Key";
        Ch: Record "WB7 Child";
        C: Text;
    begin
        Initialize();
        Parents('');
        Fill('both');
        foreach C in Companies('both') do begin
            P.ChangeCompany(C);
            P.Get('A');
            Link(P.RecordId(), 'p' + LogMgt.Co(C), C);
            CK.ChangeCompany(C);
            CK.FindFirst();
            Link(CK.RecordId(), 'ck' + LogMgt.Co(C), C);
            Ch.ChangeCompany(C);
            Ch.FindFirst();
            Link(Ch.RecordId(), 'ch' + LogMgt.Co(C), C);
        end;
        Commit();
        DoRename(Route, 'B');
        LinksSnapshot();
        Observer.Finish();
    end;

    [Test]
    procedure Links_ParentAndChild_ChangeCompany()
    begin
        Links('cc');
    end;

    [Test]
    procedure Links_ParentAndChild_RecordRefOpen()
    begin
        Links('rr');
    end;

    local procedure RidKey(RecId: RecordId) Rid: Text
    begin
        Rid := Format(RecId);
        Rid := CopyStr(Rid, StrPos(Rid, ':') + 1);
    end;

    // a link of each Company value on one row: tag + h (session company), x (the other company), b (blank)
    local procedure ThreeLinks(RecId: RecordId; Tag: Text)
    begin
        Link(RecId, Tag + 'h', CompanyName());
        Link(RecId, Tag + 'x', LogMgt.OtherCompany());
        Link(RecId, Tag + 'b', '');
    end;

    local procedure ChildLinks(Route: Text)
    var
        CK: Record "WB7 Child Key";
        CSK: Record "WB7 Child Shared Key";
        C: Text;
    begin
        Initialize();
        Parents('');
        foreach C in Companies('both') do begin
            CK.ChangeCompany(C);
            CK.Ref := 'A';
            CK.Line := 1;
            CK.Insert();
            ThreeLinks(CK.RecordId(), 'ck' + LogMgt.Co(C));
        end;
        CSK.Ref := 'A';
        CSK.Line := 1;
        CSK.Insert();
        ThreeLinks(CSK.RecordId(), 'sk');
        Commit();
        DoRename(Route, 'B');
        LinksSnapshot();
        Observer.Finish();
    end;

    [Test]
    procedure ChildRowLinks_ChangeCompany()
    begin
        ChildLinks('cc');
    end;

    [Test]
    procedure ChildRowLinks_RecordRefOpen()
    begin
        ChildLinks('rr');
    end;

    local procedure SharedParentKeyChild(Switched: Boolean)
    var
        PS: Record "WB7 Parent Shared";
        SK: Record "WB7 SChild Key";
        C: Text;
        T: Text;
    begin
        Initialize();
        PS."No." := 'A';
        PS.Insert();
        foreach C in Companies('both') do begin
            SK.ChangeCompany(C);
            SK.Ref := 'A';
            SK.Line := 1;
            SK.Insert();
            ThreeLinks(SK.RecordId(), 'sk' + LogMgt.Co(C));
        end;
        Commit();
        if Switched then
            PS.ChangeCompany(LogMgt.OtherCompany());
        PS.Get('A');
        PS.Rename('B');
        foreach C in Companies('both') do begin
            SK.ChangeCompany(C);
            T := '';
            if SK.FindSet() then
                repeat
                    T += RidKey(SK.RecordId()) + ';';
                until SK.Next() = 0;
            Observer.Observe('rows ' + LogMgt.Co(C), T);
        end;
        LinksSnapshot();
        Observer.Finish();
    end;

    [Test]
    procedure SharedParentKeyChild_ChangeCompany()
    begin
        SharedParentKeyChild(true);
    end;

    [Test]
    procedure SharedParentKeyChild_Plain()
    begin
        SharedParentKeyChild(false);
    end;

    local procedure ExtAfter(Route: Text)
    var
        P: Record "WB7 Parent";
        Lg: Record "WB7 Log";
        C: Text;
    begin
        Initialize();
        Parents('');
        C := LogMgt.OtherCompany();
        if Route = 'own' then
            C := CompanyName();
        P.ChangeCompany(C);
        P.Get('A');
        Link(P.RecordId(), 'p', C);
        Commit();
        DoRename(Route, 'B');
        Lg.SetFilter(T, 'stored*');
        Lg.FindFirst();
        Observer.Observe('in ext after', Lg.T);
        Observer.Finish();
    end;

    [Test]
    procedure ExtOnAfterRename_Stored_ChangeCompany()
    begin
        ExtAfter('cc');
    end;

    [Test]
    procedure ExtTrigger_RewritesChildren_ChangeCompany()
    begin
        TriggerShape('cc', 'EWR');
    end;

    [Test]
    procedure ExtTrigger_DeletesChildren_ChangeCompany()
    begin
        TriggerShape('cc', 'EDE');
    end;

    [Test]
    procedure ExtTrigger_RenamesAgain_ChangeCompany()
    begin
        TriggerShape('cc', 'ERN');
    end;

    [Test]
    procedure ExtTrigger_ModifiesRec_ChangeCompany()
    begin
        TriggerShape('cc', 'EMO');
    end;

    [Test]
    procedure ExtTrigger_RaisesOnFound_ChangeCompany()
    begin
        TriggerShape('cc', 'EFI');
    end;

    // Not measured on BC: refused.
    [Test]
    procedure ExtTrigger_RewritesThenRaises_ChangeCompany()
    begin
        TriggerShape('cc', 'EWF');
    end;
}
