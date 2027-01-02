codeunit 54400 "NB39 Relations"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Helper: DotNet NB10439Helper;

    local procedure Own(): Guid
    var
        Info: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        exit(Info.Id);
    end;

    local procedure Walk(Role: Text; App: Guid; Scope: Integer; Depth: Integer): Text
    var
        Arr: DotNet NB10439Relations;
        Rel: DotNet NB10439Relation;
        Result: Text;
        I: Integer;
    begin
        Arr := Helper.GetPermissionSetRelations(Role, App, Scope, Depth);
        for I := 0 to Arr.Length - 1 do begin
            Rel := Arr.GetValue(I);
            Result += StrSubstNo('%1>%2/%3/%4;', Rel.RoleId, Rel.RelatedRoleId, Rel.RelationType, Rel.Indent);
        end;
        exit(Format(Arr.Length) + ':' + Result);
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected %1 but got %2', Expected, Actual);
    end;

    [Test]
    procedure DepthFirst_SiblingsByRoleId()
    begin
        Check('5:NB39 ROOT>NB39 EXCL/1/0;NB39 EXCL>NB39 EXCLCHILD/0/1;NB39 ROOT>NB39 MID/0/0;NB39 MID>NB39 ALEAF/0/1;NB39 ROOT>NB39 ZLEAF/0/0;',
            Walk('NB39 ROOT', Own(), 0, 5));
    end;

    [Test]
    procedure DepthZero_OwnRelationsOnly()
    begin
        Check('3:NB39 ROOT>NB39 EXCL/1/0;NB39 ROOT>NB39 MID/0/0;NB39 ROOT>NB39 ZLEAF/0/0;', Walk('NB39 ROOT', Own(), 0, 0));
    end;

    [Test]
    procedure NegativeDepth_Empty()
    begin
        Check('0:', Walk('NB39 ROOT', Own(), 0, -1));
    end;

    [Test]
    procedure UnknownRole_Empty()
    begin
        Check('0:', Walk('NB39 NOSUCH', Own(), 0, 3));
    end;

    [Test]
    procedure RoleWithoutCase()
    begin
        Check('3:NB39 ROOT>NB39 EXCL/1/0;NB39 ROOT>NB39 MID/0/0;NB39 ROOT>NB39 ZLEAF/0/0;', Walk('nb39 root', Own(), 0, 0));
    end;

    // Measured Scope error: scope 2 and -1, a known Role ID, the null App ID and maxLevel 0 (review of PR 10443, HIGH 1).
    [Test]
    procedure UnknownScope_Errors()
    var
        Null: Guid;
    begin
        asserterror Walk('NB39 ROOT', Null, 2, 0);
        if GetLastErrorCode <> 'DotNetInvoke:NotImplemented' then
            Error('Wrong error code %1', GetLastErrorCode);
        if GetLastErrorText <> 'A call to Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper.GetPermissionSetRelations failed with this message: Scope' then
            Error('Wrong error text %1', GetLastErrorText);
    end;

    // The review of PR 10443 (HIGH 1) asks for the Scope error's precedence over the other argument checks. The probe
    // measured it only with an ordinary non-empty role and depth 0; an empty or malformed role, or a negative maxLevel,
    // beside a bad scope refuses.
    [Test]
    procedure ScopeWithEmptyRole_Refused()
    begin
        Walk('', Own(), 2, 0);
    end;

    [Test]
    procedure ScopeWithMalformedRole_Refused()
    begin
        Walk('NB39 RÖOT', Own(), 2, 0);
    end;

    [Test]
    procedure ScopeWithNegativeDepth_Refused()
    begin
        Walk('NB39 ROOT', Own(), 2, -1);
    end;

    [Test]
    procedure ScopeMinusOne_Errors()
    var
        Null: Guid;
    begin
        asserterror Walk('NB39 ROOT', Null, -1, 0);
        if GetLastErrorCode <> 'DotNetInvoke:NotImplemented' then
            Error('Wrong error code %1', GetLastErrorCode);
    end;

    // Unmeasured argument combinations: invalid ordinal 3, depth 1, an absent Role ID and the owning and unrelated App
    // IDs. Runtime refuses them naming the combination; BC measures the error code and text (review of PR 10443, HIGH 1).
    [Test]
    procedure ScopeWithOwningAppId_Errors()
    begin
        asserterror Walk('NB39 ROOT', Own(), 2, 0);
        if GetLastErrorCode <> 'DotNetInvoke:NotImplemented' then
            Error('Wrong error code %1 text %2', GetLastErrorCode, GetLastErrorText);
    end;

    [Test]
    procedure ScopeWithUnrelatedAppId_Errors()
    var
        Other: Guid;
    begin
        Evaluate(Other, '22222222-2222-2222-2222-222222222222');
        asserterror Walk('NB39 ROOT', Other, 2, 0);
        if GetLastErrorCode <> 'DotNetInvoke:NotImplemented' then
            Error('Wrong error code %1 text %2', GetLastErrorCode, GetLastErrorText);
    end;

    [Test]
    procedure ScopeOrdinalThree_Errors()
    var
        Null: Guid;
    begin
        asserterror Walk('NB39 ROOT', Null, 3, 0);
        if GetLastErrorCode <> 'DotNetInvoke:NotImplemented' then
            Error('Wrong error code %1 text %2', GetLastErrorCode, GetLastErrorText);
    end;

    [Test]
    procedure ScopeDepthOne_Errors()
    var
        Null: Guid;
    begin
        asserterror Walk('NB39 ROOT', Null, 2, 1);
        if GetLastErrorCode <> 'DotNetInvoke:NotImplemented' then
            Error('Wrong error code %1 text %2', GetLastErrorCode, GetLastErrorText);
    end;

    [Test]
    procedure ScopeAbsentRole_Errors()
    var
        Null: Guid;
    begin
        asserterror Walk('NB39 NOSUCH', Null, 2, 0);
        if GetLastErrorCode <> 'DotNetInvoke:NotImplemented' then
            Error('Wrong error code %1 text %2', GetLastErrorCode, GetLastErrorText);
    end;

    // The depth boundary: depth 4 ends at the last measured Indent (4); depth 5 reaches Indent 5, depth 6 is past the
    // final edge, and the negative minimum boundary is measured apart (review of PR 10443, HIGH 4). Measured on the local
    // on-prem instance (review round 3, HIGH 1): every depth is served by the walk rule.
    [Test]
    procedure DepthBoundary_Four()
    begin
        Check('5:NB39 L1>NB39 L2/0/0;NB39 L2>NB39 L3/0/1;NB39 L3>NB39 L4/0/2;NB39 L4>NB39 L5/0/3;NB39 L5>NB39 L6/0/4;',
            Walk('NB39 L1', Own(), 0, 4));
    end;

    [Test]
    procedure DepthBoundary_Five()
    begin
        Check('6:NB39 L1>NB39 L2/0/0;NB39 L2>NB39 L3/0/1;NB39 L3>NB39 L4/0/2;NB39 L4>NB39 L5/0/3;NB39 L5>NB39 L6/0/4;NB39 L6>NB39 L7/0/5;',
            Walk('NB39 L1', Own(), 0, 5));
    end;

    [Test]
    procedure DepthBoundary_Six()
    begin
        Check('6:NB39 L1>NB39 L2/0/0;NB39 L2>NB39 L3/0/1;NB39 L3>NB39 L4/0/2;NB39 L4>NB39 L5/0/3;NB39 L5>NB39 L6/0/4;NB39 L6>NB39 L7/0/5;',
            Walk('NB39 L1', Own(), 0, 6));
    end;

    // A chain of twelve in System scope: depth 5 lists Indent 0 to 5, depth 12 and the large value list every edge
    // (Indent 0 to 10).
    [Test]
    procedure DepthLongChain_System()
    begin
        Check('6:NB39 Q1>NB39 Q2/0/0;NB39 Q2>NB39 Q3/0/1;NB39 Q3>NB39 Q4/0/2;NB39 Q4>NB39 Q5/0/3;NB39 Q5>NB39 Q6/0/4;NB39 Q6>NB39 Q7/0/5;',
            Walk('NB39 Q1', Own(), 0, 5));
        Check('11:NB39 Q1>NB39 Q2/0/0;NB39 Q2>NB39 Q3/0/1;NB39 Q3>NB39 Q4/0/2;NB39 Q4>NB39 Q5/0/3;NB39 Q5>NB39 Q6/0/4;NB39 Q6>NB39 Q7/0/5;NB39 Q7>NB39 Q8/0/6;NB39 Q8>NB39 Q9/0/7;NB39 Q9>NB39 Q10/0/8;NB39 Q10>NB39 Q11/0/9;NB39 Q11>NB39 Q12/0/10;',
            Walk('NB39 Q1', Own(), 0, 2147483647));
    end;

    // The same chain in Tenant scope: depth 5 and the large value (twelve sets, Indent 0 to 10).
    [Test]
    procedure DepthLongChain_Tenant()
    var
        Null: Guid;
    begin
        InsertRel('NB39 TQ1', 'NB39 TQ2');
        InsertRel('NB39 TQ2', 'NB39 TQ3');
        InsertRel('NB39 TQ3', 'NB39 TQ4');
        InsertRel('NB39 TQ4', 'NB39 TQ5');
        InsertRel('NB39 TQ5', 'NB39 TQ6');
        InsertRel('NB39 TQ6', 'NB39 TQ7');
        InsertRel('NB39 TQ7', 'NB39 TQ8');
        InsertRel('NB39 TQ8', 'NB39 TQ9');
        InsertRel('NB39 TQ9', 'NB39 TQ10');
        InsertRel('NB39 TQ10', 'NB39 TQ11');
        InsertRel('NB39 TQ11', 'NB39 TQ12');
        Check('6:NB39 TQ1>NB39 TQ2/0/0;NB39 TQ2>NB39 TQ3/0/1;NB39 TQ3>NB39 TQ4/0/2;NB39 TQ4>NB39 TQ5/0/3;NB39 TQ5>NB39 TQ6/0/4;NB39 TQ6>NB39 TQ7/0/5;',
            Walk('NB39 TQ1', Null, 1, 5));
        Check('11:NB39 TQ1>NB39 TQ2/0/0;NB39 TQ2>NB39 TQ3/0/1;NB39 TQ3>NB39 TQ4/0/2;NB39 TQ4>NB39 TQ5/0/3;NB39 TQ5>NB39 TQ6/0/4;NB39 TQ6>NB39 TQ7/0/5;NB39 TQ7>NB39 TQ8/0/6;NB39 TQ8>NB39 TQ9/0/7;NB39 TQ9>NB39 TQ10/0/8;NB39 TQ10>NB39 TQ11/0/9;NB39 TQ11>NB39 TQ12/0/10;',
            Walk('NB39 TQ1', Null, 1, 2147483647));
    end;

    [Test]
    procedure DepthMinInteger_Refused()
    begin
        Walk('NB39 L1', Own(), 0, -2147483648);
    end;

    // Punctuation matrix (review of PR 10443, HIGH 3): the measured cell is Tenant scope after a shared prefix with a
    // character after the punctuation; System, beginning and end are probes on BC.
    [Test]
    procedure SiblingOrder_PunctuationPositions()
    begin
        Check('4:NB39 ORDER>NB39 TB/0/0;NB39 ORDER>NB39 TB 2/0/0;NB39 ORDER>NB39 TB_3/0/0;NB39 ORDER>NB39 TB-4/0/0;',
            Walk('NB39 ORDER', Own(), 0, 0));
    end;

    [Test]
    procedure SiblingOrder_PunctuationBeginning()
    begin
        Check('2:NB39 POSB>_NB39 A/0/0;NB39 POSB>-NB39 A/0/0;', Walk('NB39 POSB', Own(), 0, 0));
    end;

    [Test]
    procedure SiblingOrder_PunctuationEnd()
    begin
        Check('2:NB39 POSE>NB39 END_/0/0;NB39 POSE>NB39 END-/0/0;', Walk('NB39 POSE', Own(), 0, 0));
    end;

    [Test]
    procedure SiblingOrder_TenantMiddle()
    var
        Null: Guid;
    begin
        InsertRel('NB39 TORD', 'NB39 TB');
        InsertRel('NB39 TORD', 'NB39 TB 2');
        InsertRel('NB39 TORD', 'NB39 TB_3');
        InsertRel('NB39 TORD', 'NB39 TB-4');
        Check('4:NB39 TORD>NB39 TB/0/0;NB39 TORD>NB39 TB 2/0/0;NB39 TORD>NB39 TB_3/0/0;NB39 TORD>NB39 TB-4/0/0;',
            Walk('NB39 TORD', Null, 1, 0));
    end;

    [Test]
    procedure SiblingOrder_TenantBeginning()
    var
        Null: Guid;
    begin
        InsertRel('NB39 TPOSB', '_NB39 A');
        InsertRel('NB39 TPOSB', '-NB39 A');
        Check('2:NB39 TPOSB>_NB39 A/0/0;NB39 TPOSB>-NB39 A/0/0;', Walk('NB39 TPOSB', Null, 1, 0));
    end;

    [Test]
    procedure SiblingOrder_TenantEnd()
    var
        Null: Guid;
    begin
        InsertRel('NB39 TEND', 'NB39 END_');
        InsertRel('NB39 TEND', 'NB39 END-');
        Check('2:NB39 TEND>NB39 END_/0/0;NB39 TEND>NB39 END-/0/0;', Walk('NB39 TEND', Null, 1, 0));
    end;

    // A proper prefix in System scope (review round 3, HIGH 3): measured on the local on-prem instance, the shorter name
    // sorts first (TA, TB, TBZ, TBZQ).
    [Test]
    procedure SiblingOrder_SystemProperPrefix()
    begin
        Check('4:NB39 PFX>NB39 TA/0/0;NB39 PFX>NB39 TB/0/0;NB39 PFX>NB39 TBZ/0/0;NB39 PFX>NB39 TBZQ/0/0;', Walk('NB39 PFX', Own(), 0, 0));
    end;

    // A proper prefix in System scope where the longer name continues with space, `_`, `-`, `.`, `(`, a digit and an
    // unmeasured character (review of PR 10443, round 4, HIGH 2): the shorter name sorts first, measured on the local
    // on-prem instance (probe-branch cells O_SYS_PFX_*).
    [Test]
    procedure SiblingOrder_SystemProperPrefix_Space()
    begin
        Check('2:NB39 PS1>NB39 QA/0/0;NB39 PS1>NB39 QA 1/0/0;', Walk('NB39 PS1', Own(), 0, 0));
    end;

    [Test]
    procedure SiblingOrder_SystemProperPrefix_Underscore()
    begin
        Check('2:NB39 PS2>NB39 QB/0/0;NB39 PS2>NB39 QB_1/0/0;', Walk('NB39 PS2', Own(), 0, 0));
    end;

    [Test]
    procedure SiblingOrder_SystemProperPrefix_Hyphen()
    begin
        Check('2:NB39 PS3>NB39 QC/0/0;NB39 PS3>NB39 QC-1/0/0;', Walk('NB39 PS3', Own(), 0, 0));
    end;

    [Test]
    procedure SiblingOrder_SystemProperPrefix_Dot()
    begin
        Check('2:NB39 PS4>NB39 QD/0/0;NB39 PS4>NB39 QD.1/0/0;', Walk('NB39 PS4', Own(), 0, 0));
    end;

    [Test]
    procedure SiblingOrder_SystemProperPrefix_Paren()
    begin
        Check('2:NB39 PS5>NB39 QE/0/0;NB39 PS5>NB39 QE(1)/0/0;', Walk('NB39 PS5', Own(), 0, 0));
    end;

    [Test]
    procedure SiblingOrder_SystemProperPrefix_Digit()
    begin
        Check('2:NB39 PS6>NB39 QF/0/0;NB39 PS6>NB39 QF1/0/0;', Walk('NB39 PS6', Own(), 0, 0));
    end;

    [Test]
    procedure SiblingOrder_SystemProperPrefix_UnmeasuredPlus()
    begin
        Check('2:NB39 PS7>NB39 QG/0/0;NB39 PS7>NB39 QG+1/0/0;', Walk('NB39 PS7', Own(), 0, 0));
    end;

    [Test]
    procedure SiblingOrder_SystemProperPrefix_UnmeasuredBang()
    begin
        Check('2:NB39 PS8>NB39 QH/0/0;NB39 PS8>NB39 QH!1/0/0;', Walk('NB39 PS8', Own(), 0, 0));
    end;

    // Equal Role IDs in Tenant scope (review round 3, HIGH 3): the null App ID first, then the own App ID, measured on the
    // local on-prem instance and pinned by corpus PR 2029 T_Order.
    [Test]
    procedure SiblingOrder_TenantEqualNames()
    var
        Null: Guid;
        Arr: DotNet NB10439Relations;
        Rel: DotNet NB10439Relation;
        TenantRel: Record "Tenant Permission Set Rel.";
    begin
        TenantRel."App ID" := Null;
        TenantRel."Role ID" := 'NB39 TEQ';
        TenantRel."Related App ID" := Null;
        TenantRel."Related Role ID" := 'NB39 EQ';
        TenantRel."Related Scope" := 1;
        TenantRel.Type := 0;
        TenantRel.Insert();
        TenantRel.Init();
        TenantRel."App ID" := Null;
        TenantRel."Role ID" := 'NB39 TEQ';
        TenantRel."Related App ID" := Own();
        TenantRel."Related Role ID" := 'NB39 EQ';
        TenantRel."Related Scope" := 0;
        TenantRel.Type := 0;
        TenantRel.Insert();
        Arr := Helper.GetPermissionSetRelations('NB39 TEQ', Null, 1, 0);
        if Arr.Length <> 2 then
            Error('Length %1', Arr.Length);
        Rel := Arr.GetValue(0);
        if (Rel.RelatedAppId <> Null) or (Rel.RelatedScope <> 1) then
            Error('first RelatedAppId %1 RelatedScope %2', Rel.RelatedAppId, Rel.RelatedScope);
        Rel := Arr.GetValue(1);
        if (Rel.RelatedAppId <> Own()) or (Rel.RelatedScope <> 0) then
            Error('second RelatedAppId %1 RelatedScope %2', Rel.RelatedAppId, Rel.RelatedScope);
    end;

    // Equal Role IDs in Tenant scope with the null App ID carrying Related Scope System and the own App ID carrying
    // Related Scope Tenant (review of PR 10443, round 4, HIGH 1; round 5, MED 2): the Tenant relation table refuses the
    // null-App System row at insert with code DB:Ok (probe-branch cells O_TEN_EQ_SYS_TEN and O_TEN_EQ_SYS_TEN_BASE,
    // measured on BC 27.6), so the pair cannot be stored and has no measured order.
    [Test]
    procedure SiblingOrder_TenantEqualNames_NullSystemOwnTenant()
    var
        Null: Guid;
        TenantRel: Record "Tenant Permission Set Rel.";
    begin
        TenantRel."App ID" := Null;
        TenantRel."Role ID" := 'NB39 TEQA';
        TenantRel."Related App ID" := Null;
        TenantRel."Related Role ID" := 'NB39 EQA';
        TenantRel."Related Scope" := 0;
        TenantRel.Type := 0;
        asserterror TenantRel.Insert();
        if GetLastErrorCode <> 'DB:Ok' then
            Error('Wrong error code %1 text %2', GetLastErrorCode, GetLastErrorText);
        if GetLastErrorText <> 'The field ''App ID'' cannot be empty for permission sets of scope ''System''.' then
            Error('Wrong error text %1', GetLastErrorText);
    end;

    // The shapes of that insert the refusal does not serve keep the accepted write: SUPER and SECURITY (another error on BC,
    // al-runner issue 10493), Type Exclude, a used return value and another language.
    [Test]
    procedure SystemRelationWithoutApp_OtherInserts_Accepted()
    begin
        InsertSystemRelation('NB39 OTHER', 'SUPER', 0);
        InsertSystemRelation('NB39 OTHER', 'SECURITY', 0);
        InsertSystemRelation('NB39 OTHER', 'NB39 A', 1);
        if not TryInsertSystemRelation('NB39 OTHER', 'NB39 B') then
            Error('The insert answered false');
        GlobalLanguage(1031);
        InsertSystemRelation('NB39 OTHER', 'NB39 C', 0);
    end;

    // The walk that reaches a set with such a stored row refuses.
    [Test]
    procedure SystemRelationWithoutApp_Walk_Refused()
    var
        Null: Guid;
    begin
        InsertSystemRelation('NB39 NOAPP', 'NB39 A', 1);
        Walk('NB39 NOAPP', Null, 1, 0);
    end;

    local procedure InsertSystemRelation(Role: Code[30]; RelatedRole: Code[30]; RelationType: Integer)
    var
        TenantRel: Record "Tenant Permission Set Rel.";
    begin
        TenantRel."Role ID" := Role;
        TenantRel."Related Role ID" := RelatedRole;
        TenantRel."Related Scope" := 0;
        TenantRel.Type := RelationType;
        TenantRel.Insert();
    end;

    local procedure TryInsertSystemRelation(Role: Code[30]; RelatedRole: Code[30]): Boolean
    var
        TenantRel: Record "Tenant Permission Set Rel.";
    begin
        TenantRel."Role ID" := Role;
        TenantRel."Related Role ID" := RelatedRole;
        TenantRel."Related Scope" := 0;
        TenantRel.Type := 0;
        exit(TenantRel.Insert());
    end;

    // Equal Role IDs in Tenant scope where both related scopes are Tenant (review of PR 10443, round 4, HIGH 1): the null
    // App ID sorts first, measured on the local on-prem instance (probe-branch cell O_TEN_EQ_TEN_TEN).
    [Test]
    procedure SiblingOrder_TenantEqualNames_BothTenant()
    var
        Null: Guid;
        Arr: DotNet NB10439Relations;
        Rel: DotNet NB10439Relation;
        TenantRel: Record "Tenant Permission Set Rel.";
    begin
        TenantRel."App ID" := Null;
        TenantRel."Role ID" := 'NB39 TEQB';
        TenantRel."Related App ID" := Null;
        TenantRel."Related Role ID" := 'NB39 EQB';
        TenantRel."Related Scope" := 1;
        TenantRel.Type := 0;
        TenantRel.Insert();
        TenantRel.Init();
        TenantRel."App ID" := Null;
        TenantRel."Role ID" := 'NB39 TEQB';
        TenantRel."Related App ID" := Own();
        TenantRel."Related Role ID" := 'NB39 EQB';
        TenantRel."Related Scope" := 1;
        TenantRel.Type := 0;
        TenantRel.Insert();
        Arr := Helper.GetPermissionSetRelations('NB39 TEQB', Null, 1, 0);
        if Arr.Length <> 2 then
            Error('Length %1', Arr.Length);
        Rel := Arr.GetValue(0);
        if (Rel.RelatedAppId <> Null) or (Rel.RelatedScope <> 1) then
            Error('first RelatedAppId %1 RelatedScope %2', Rel.RelatedAppId, Rel.RelatedScope);
        Rel := Arr.GetValue(1);
        if (Rel.RelatedAppId <> Own()) or (Rel.RelatedScope <> 1) then
            Error('second RelatedAppId %1 RelatedScope %2', Rel.RelatedAppId, Rel.RelatedScope);
    end;

    // Two siblings whose Role IDs share '@', whose sort position was not measured: the order refuses (review of PR 10443,
    // HIGH 7).
    [Test]
    procedure SiblingOrder_SharedUnmeasured_Refused()
    begin
        Walk('NB39 UNM', Own(), 0, 0);
    end;

    // A stored Tenant relation whose Related Scope or Type is outside the measured ordinals refuses when the walk reaches
    // its set (review of PR 10443, HIGH 5).
    [Test]
    procedure TenantBadRelatedScope_Refused()
    var
        Null: Guid;
        Rel: Record "Tenant Permission Set Rel.";
    begin
        Rel."Role ID" := 'NB39 BADS';
        Rel."Related Role ID" := 'NB39 MID';
        Rel."Related Scope" := 2;
        Rel.Type := 0;
        Rel.Insert();
        Walk('NB39 BADS', Null, 1, 1);
    end;

    [Test]
    procedure TenantBadType_Refused()
    var
        Null: Guid;
        Rel: Record "Tenant Permission Set Rel.";
    begin
        Rel."Role ID" := 'NB39 BADT';
        Rel."Related Role ID" := 'NB39 MID';
        Rel."Related Scope" := 1;
        Rel.Type := 2;
        Rel.Insert();
        Walk('NB39 BADT', Null, 1, 1);
    end;

    // A base set that excludes ADD1 and a same-app extension that includes it share the direct table's key. Main lists the
    // include first, so the direct read keeps Include (review of PR 10443, HIGH 3).
    [Test]
    procedure DirectTableCollisionKeepsInclude()
    var
        Rel: Record "Metadata Permission Set Rel.";
    begin
        Rel.SetRange("Role ID", 'NBX DCOL');
        Rel.SetRange("Related Role ID", 'NBX ADD1');
        if not Rel.FindFirst() then
            Error('no row for NBX DCOL>NBX ADD1');
        if Rel.Type <> Rel.Type::Include then
            Error('Type %1', Rel.Type);
    end;

    // 27.5 and 28.5 ignore an App ID that is not the set's app and answer its relations (the test of the other major fails:
    // both tests run on every major).
    [Test]
    procedure NullAppForMetadataSet_Ignored27And28()
    var
        Null: Guid;
    begin
        Check('3:NB39 ROOT>NB39 EXCL/1/0;NB39 ROOT>NB39 MID/0/0;NB39 ROOT>NB39 ZLEAF/0/0;', Walk('NB39 ROOT', Null, 0, 0));
    end;

    // 29.0 answers none.
    [Test]
    procedure NullAppForMetadataSet_None29()
    var
        Null: Guid;
    begin
        Check('0:', Walk('NB39 ROOT', Null, 0, 0));
    end;

    [Test]
    procedure TenantScope_NoRowsForMetadataSet()
    var
        Null: Guid;
    begin
        Check('0:', Walk('NB39 ROOT', Null, 1, 3));
    end;

    [Test]
    procedure TenantScope_UnknownScope_Errors()
    var
        Null: Guid;
    begin
        InsertRel('NB39 TC', 'NB39 TD');
        asserterror Walk('NB39 TC', Null, 2, 0);
        if GetLastErrorCode <> 'DotNetInvoke:NotImplemented' then
            Error('Wrong error code %1 text %2', GetLastErrorCode, GetLastErrorText);
    end;

    [Test]
    procedure TenantScope_ChainAndCycle()
    var
        Null: Guid;
    begin
        InsertRel('NB39 TA', 'NB39 TB');
        InsertRel('NB39 TB', 'NB39 TA');
        Check('1:NB39 TA>NB39 TB/0/0;', Walk('NB39 TA', Null, 1, 4));
    end;

    [Test]
    procedure Status_Refused()
    var
        Arr: DotNet NB10439Relations;
        Rel: DotNet NB10439Relation;
        Dummy: Integer;
    begin
        Arr := Helper.GetPermissionSetRelations('NB39 ROOT', Own(), 0, 0);
        Rel := Arr.GetValue(0);
        Dummy := Rel.Status;
    end;

    local procedure InsertRel(RoleId: Code[20]; RelatedRole: Code[20])
    var
        TenantRel: Record "Tenant Permission Set Rel.";
        Null: Guid;
    begin
        TenantRel."App ID" := Null;
        TenantRel."Role ID" := RoleId;
        TenantRel."Related App ID" := Null;
        TenantRel."Related Role ID" := RelatedRole;
        TenantRel."Related Scope" := 1;
        TenantRel.Type := 0;
        TenantRel.Insert();
    end;
}
