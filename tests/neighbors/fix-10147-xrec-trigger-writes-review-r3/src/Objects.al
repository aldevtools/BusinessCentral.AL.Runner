// local object: the table, its table extensions and the subscribers that write xRec at each site of an operation are what the tests measure.
// Objects of the xRec operation-buffer probe (al-runner issue 10170, pull request 10173). Every trigger site of the table
// "REC XOpBuf Row" and of its table extension logs Rec and xRec into "REC XOpBuf Log" (Log.Site) and then runs the action that the
// test armed for that site (Log.SetAct(site, action); the actions are the writes and reads of XRecOpBufferTests.al). The table
// "REC XOpBuf Inner" runs an inner Insert from a trigger; "REC XOpBuf Multi" has four table extensions of this app with code in three.
// Fixtures used: own objects 84900-84912 (this file and XRecOpBufferTests.al), Probe Observer (codeunit 69160) in the tests.
//   table 84900 "REC XOpBuf Row": every table trigger. tableextension 84901: every Before/On/After trigger. codeunit 84911
//   "REC XOpBuf Subs": manually bound Insert/Delete/Rename event subscribers, "Yes" and "No" for RunTrigger. codeunit 84909
//   "REC XOpBuf Log": the log, SingleInstance, used by the one test codeunit 84912 only. codeunit 84910 "REC XOpBuf Helper":
//   writers that take xRec by var and Fill(), which makes the other temporary record.
table 84900 "REC XOpBuf Row"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; K; Code[10]) { }
        field(2; FldA; Code[10]) { }
        field(3; FldB; Integer) { }
        field(4; FldC; Code[10]) { }
        field(5; DecF; Decimal) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
        key(Sec; FldA) { }
    }
    var
        Log: Codeunit "REC XOpBuf Log";
        Helper: Codeunit "REC XOpBuf Helper";
    trigger OnInsert()
    var
        V: Variant;
        RR: RecordRef;
        FR: FieldRef;
        Act: Text;
        Other: Record "REC XOpBuf Row" temporary;
        OtherS: Record "REC XOpBuf Row";
        Inner: Record "REC XOpBuf Inner";
    begin
        Log.Site('T.I', Rec, xRec);
        Act := Log.ActAt('T.I');
        if Act <> '' then begin
            case Act of
                'VOrig':
                    begin V := xRec; Log.KeepV(V); end;
                'VWrit':
                    begin xRec.FldC := 'TW'; V := xRec; Log.KeepV(V); end;
                'VThenW':
                    begin V := xRec; Log.KeepV(V); xRec.FldC := 'TW'; end;
                'ROrig':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RThenW':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); xRec.FldC := 'TW'; end;
                'FOrig':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FThenW':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); xRec.FldC := 'TW'; end;
                'C':
                    xRec.FldC := 'TW';
                'Init':
                    xRec.Init();
                'Filter':
                    xRec.SetRange(FldA, 'FA');
                'FilterC':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'ProcC':
                    Rec.WProcC();
                'ProcInit':
                    Rec.WProcInit();
                'ProcFilter':
                    Rec.WProcFilter();
                'VarC':
                    Helper.VarC(xRec);
                'VarInit':
                    Helper.VarInit(xRec);
                'VarFilter':
                    Helper.VarFilter(xRec);
                'gFG':
                    Log.AddText('g FilterGroup=' + Format(xRec.FilterGroup()));
                'gMO':
                    Log.AddText('g MarkedOnly=' + Format(xRec.MarkedOnly()));
                'gAsc':
                    Log.AddText('g Ascending=' + Format(xRec.Ascending()));
                'gSV':
                    Log.AddText('g GetView=' + xRec.GetView());
                'gF':
                    Log.AddText('g GetFilter=' + xRec.GetFilter(FldA));
                'gHF':
                    Log.AddText('g HasFilter=' + Format(xRec.HasFilter()));
                'gMk':
                    Log.AddText('g Mark=' + Format(xRec.Mark()));
                'gCK':
                    Log.AddText('g CurrentKey=' + xRec.CurrentKey());
                'sFG':
                    xRec.FilterGroup(2);
                'sFG0':
                    begin xRec.FilterGroup(2); xRec.SetRange(FldA, 'FA'); xRec.FilterGroup(0); end;
                'sMO':
                    xRec.MarkedOnly(true);
                'sAsc':
                    xRec.Ascending(false);
                'sSV':
                    xRec.SetView('SORTING(FldA) WHERE(FldA=CONST(FA))');
                'sMk':
                    xRec.Mark(true);
                'sMkR':
                    begin xRec.Mark(true); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); xRec.MarkedOnly(true); Log.AddText('m n=' + Format(xRec.Count()) + ' rn=' + Format(Rec.Count())); end;
                'sClMR':
                    begin xRec.Mark(true); xRec.ClearMarks(); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); end;
                'sClM':
                    xRec.ClearMarks();
                'sSRF':
                    xRec.SetRecFilter();
                'sCFi':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilter(FldA, Other.FldA); end;
                'sCFo':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilter(FldA, xRec.FldA); end;
                'sCFs':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilters(Other); end;
                'sCFx':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilters(xRec); end;
                'sChC':
                    xRec.ChangeCompany(CompanyName());
                'GetHit':
                    if xRec.Get('S') then;
                'GetMiss':
                    if xRec.Get('NOPE') then;
                'GetHitW':
                    begin if xRec.Get('S') then; xRec.FldC := 'TW'; end;
                'GetMissW':
                    begin if xRec.Get('NOPE') then; xRec.FldC := 'TW'; end;
                'Inner':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); end;
                'InnerW':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); xRec.FldC := 'TW'; end;
                'CopyRec':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'CopyO0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other); end;
                'CopyO1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other); end;
                'CopyO3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other); end;
                'CopyT0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other, true); end;
                'CopyT1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other, true); end;
                'CopyT3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other, true); end;
                'CopyS':
                    begin xRec.Copy(OtherS); end;
                'CopyST':
                    begin xRec.Copy(OtherS, true); end;
            end;
            Log.Site('T.I+', Rec, xRec);
        end;
    end;

    trigger OnDelete()
    var
        V: Variant;
        RR: RecordRef;
        FR: FieldRef;
        Act: Text;
        Other: Record "REC XOpBuf Row" temporary;
        OtherS: Record "REC XOpBuf Row";
        Inner: Record "REC XOpBuf Inner";
    begin
        Log.Site('T.D', Rec, xRec);
        Act := Log.ActAt('T.D');
        if Act <> '' then begin
            case Act of
                'VOrig':
                    begin V := xRec; Log.KeepV(V); end;
                'VWrit':
                    begin xRec.FldC := 'TW'; V := xRec; Log.KeepV(V); end;
                'VThenW':
                    begin V := xRec; Log.KeepV(V); xRec.FldC := 'TW'; end;
                'ROrig':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RThenW':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); xRec.FldC := 'TW'; end;
                'FOrig':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FThenW':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); xRec.FldC := 'TW'; end;
                'C':
                    xRec.FldC := 'TW';
                'Init':
                    xRec.Init();
                'Filter':
                    xRec.SetRange(FldA, 'FA');
                'FilterC':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'ProcC':
                    Rec.WProcC();
                'ProcInit':
                    Rec.WProcInit();
                'ProcFilter':
                    Rec.WProcFilter();
                'VarC':
                    Helper.VarC(xRec);
                'VarInit':
                    Helper.VarInit(xRec);
                'VarFilter':
                    Helper.VarFilter(xRec);
                'gFG':
                    Log.AddText('g FilterGroup=' + Format(xRec.FilterGroup()));
                'gMO':
                    Log.AddText('g MarkedOnly=' + Format(xRec.MarkedOnly()));
                'gAsc':
                    Log.AddText('g Ascending=' + Format(xRec.Ascending()));
                'gSV':
                    Log.AddText('g GetView=' + xRec.GetView());
                'gF':
                    Log.AddText('g GetFilter=' + xRec.GetFilter(FldA));
                'gHF':
                    Log.AddText('g HasFilter=' + Format(xRec.HasFilter()));
                'gMk':
                    Log.AddText('g Mark=' + Format(xRec.Mark()));
                'gCK':
                    Log.AddText('g CurrentKey=' + xRec.CurrentKey());
                'sFG':
                    xRec.FilterGroup(2);
                'sFG0':
                    begin xRec.FilterGroup(2); xRec.SetRange(FldA, 'FA'); xRec.FilterGroup(0); end;
                'sMO':
                    xRec.MarkedOnly(true);
                'sAsc':
                    xRec.Ascending(false);
                'sSV':
                    xRec.SetView('SORTING(FldA) WHERE(FldA=CONST(FA))');
                'sMk':
                    xRec.Mark(true);
                'sMkR':
                    begin xRec.Mark(true); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); xRec.MarkedOnly(true); Log.AddText('m n=' + Format(xRec.Count()) + ' rn=' + Format(Rec.Count())); end;
                'sClMR':
                    begin xRec.Mark(true); xRec.ClearMarks(); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); end;
                'sClM':
                    xRec.ClearMarks();
                'sSRF':
                    xRec.SetRecFilter();
                'sCFi':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilter(FldA, Other.FldA); end;
                'sCFo':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilter(FldA, xRec.FldA); end;
                'sCFs':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilters(Other); end;
                'sCFx':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilters(xRec); end;
                'sChC':
                    xRec.ChangeCompany(CompanyName());
                'GetHit':
                    if xRec.Get('S') then;
                'GetMiss':
                    if xRec.Get('NOPE') then;
                'GetHitW':
                    begin if xRec.Get('S') then; xRec.FldC := 'TW'; end;
                'GetMissW':
                    begin if xRec.Get('NOPE') then; xRec.FldC := 'TW'; end;
                'Inner':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); end;
                'InnerW':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); xRec.FldC := 'TW'; end;
                'CopyRec':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'CopyO0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other); end;
                'CopyO1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other); end;
                'CopyO3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other); end;
                'CopyT0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other, true); end;
                'CopyT1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other, true); end;
                'CopyT3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other, true); end;
                'CopyS':
                    begin xRec.Copy(OtherS); end;
                'CopyST':
                    begin xRec.Copy(OtherS, true); end;
            end;
            Log.Site('T.D+', Rec, xRec);
        end;
    end;

    trigger OnRename()
    var
        V: Variant;
        RR: RecordRef;
        FR: FieldRef;
        Act: Text;
        Other: Record "REC XOpBuf Row" temporary;
        OtherS: Record "REC XOpBuf Row";
        Inner: Record "REC XOpBuf Inner";
    begin
        Log.Site('T.R', Rec, xRec);
        Act := Log.ActAt('T.R');
        if Act <> '' then begin
            case Act of
                'VOrig':
                    begin V := xRec; Log.KeepV(V); end;
                'VWrit':
                    begin xRec.FldC := 'TW'; V := xRec; Log.KeepV(V); end;
                'VThenW':
                    begin V := xRec; Log.KeepV(V); xRec.FldC := 'TW'; end;
                'ROrig':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RThenW':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); xRec.FldC := 'TW'; end;
                'FOrig':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FThenW':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); xRec.FldC := 'TW'; end;
                'C':
                    xRec.FldC := 'TW';
                'Init':
                    xRec.Init();
                'Filter':
                    xRec.SetRange(FldA, 'FA');
                'FilterC':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'ProcC':
                    Rec.WProcC();
                'ProcInit':
                    Rec.WProcInit();
                'ProcFilter':
                    Rec.WProcFilter();
                'VarC':
                    Helper.VarC(xRec);
                'VarInit':
                    Helper.VarInit(xRec);
                'VarFilter':
                    Helper.VarFilter(xRec);
                'gFG':
                    Log.AddText('g FilterGroup=' + Format(xRec.FilterGroup()));
                'gMO':
                    Log.AddText('g MarkedOnly=' + Format(xRec.MarkedOnly()));
                'gAsc':
                    Log.AddText('g Ascending=' + Format(xRec.Ascending()));
                'gSV':
                    Log.AddText('g GetView=' + xRec.GetView());
                'gF':
                    Log.AddText('g GetFilter=' + xRec.GetFilter(FldA));
                'gHF':
                    Log.AddText('g HasFilter=' + Format(xRec.HasFilter()));
                'gMk':
                    Log.AddText('g Mark=' + Format(xRec.Mark()));
                'gCK':
                    Log.AddText('g CurrentKey=' + xRec.CurrentKey());
                'sFG':
                    xRec.FilterGroup(2);
                'sFG0':
                    begin xRec.FilterGroup(2); xRec.SetRange(FldA, 'FA'); xRec.FilterGroup(0); end;
                'sMO':
                    xRec.MarkedOnly(true);
                'sAsc':
                    xRec.Ascending(false);
                'sSV':
                    xRec.SetView('SORTING(FldA) WHERE(FldA=CONST(FA))');
                'sMk':
                    xRec.Mark(true);
                'sMkR':
                    begin xRec.Mark(true); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); xRec.MarkedOnly(true); Log.AddText('m n=' + Format(xRec.Count()) + ' rn=' + Format(Rec.Count())); end;
                'sClMR':
                    begin xRec.Mark(true); xRec.ClearMarks(); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); end;
                'sClM':
                    xRec.ClearMarks();
                'sSRF':
                    xRec.SetRecFilter();
                'sCFi':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilter(FldA, Other.FldA); end;
                'sCFo':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilter(FldA, xRec.FldA); end;
                'sCFs':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilters(Other); end;
                'sCFx':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilters(xRec); end;
                'sChC':
                    xRec.ChangeCompany(CompanyName());
                'GetHit':
                    if xRec.Get('S') then;
                'GetMiss':
                    if xRec.Get('NOPE') then;
                'GetHitW':
                    begin if xRec.Get('S') then; xRec.FldC := 'TW'; end;
                'GetMissW':
                    begin if xRec.Get('NOPE') then; xRec.FldC := 'TW'; end;
                'Inner':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); end;
                'InnerW':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); xRec.FldC := 'TW'; end;
                'CopyRec':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'CopyO0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other); end;
                'CopyO1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other); end;
                'CopyO3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other); end;
                'CopyT0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other, true); end;
                'CopyT1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other, true); end;
                'CopyT3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other, true); end;
                'CopyS':
                    begin xRec.Copy(OtherS); end;
                'CopyST':
                    begin xRec.Copy(OtherS, true); end;
            end;
            Log.Site('T.R+', Rec, xRec);
        end;
    end;

    procedure ReadX()
    begin
        Log.Site('P.X', Rec, xRec);
    end;

    procedure WProcC()
    begin
        xRec.FldC := 'PMUT';
    end;

    procedure WProcInit()
    begin
        xRec.Init();
    end;

    procedure WProcFilter()
    begin
        xRec.SetRange(FldA, 'FA');
        xRec.FldC := 'PC';
    end;
}

tableextension 84901 "REC XOpBuf Row Ext" extends "REC XOpBuf Row"
{
    var
        Log: Codeunit "REC XOpBuf Log";
        Helper: Codeunit "REC XOpBuf Helper";

    trigger OnBeforeInsert()
    var
        V: Variant;
        RR: RecordRef;
        FR: FieldRef;
        Act: Text;
        Other: Record "REC XOpBuf Row" temporary;
        OtherS: Record "REC XOpBuf Row";
        Inner: Record "REC XOpBuf Inner";
    begin
        Log.Site('E.BI', Rec, xRec);
        Act := Log.ActAt('E.BI');
        if Act <> '' then begin
            case Act of
                'VOrig':
                    begin V := xRec; Log.KeepV(V); end;
                'VWrit':
                    begin xRec.FldC := 'TW'; V := xRec; Log.KeepV(V); end;
                'VThenW':
                    begin V := xRec; Log.KeepV(V); xRec.FldC := 'TW'; end;
                'ROrig':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RThenW':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); xRec.FldC := 'TW'; end;
                'FOrig':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FThenW':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); xRec.FldC := 'TW'; end;
                'C':
                    xRec.FldC := 'TW';
                'Init':
                    xRec.Init();
                'Filter':
                    xRec.SetRange(FldA, 'FA');
                'FilterC':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'ProcC':
                    Rec.WProcC();
                'ProcInit':
                    Rec.WProcInit();
                'ProcFilter':
                    Rec.WProcFilter();
                'VarC':
                    Helper.VarC(xRec);
                'VarInit':
                    Helper.VarInit(xRec);
                'VarFilter':
                    Helper.VarFilter(xRec);
                'gFG':
                    Log.AddText('g FilterGroup=' + Format(xRec.FilterGroup()));
                'gMO':
                    Log.AddText('g MarkedOnly=' + Format(xRec.MarkedOnly()));
                'gAsc':
                    Log.AddText('g Ascending=' + Format(xRec.Ascending()));
                'gSV':
                    Log.AddText('g GetView=' + xRec.GetView());
                'gF':
                    Log.AddText('g GetFilter=' + xRec.GetFilter(FldA));
                'gHF':
                    Log.AddText('g HasFilter=' + Format(xRec.HasFilter()));
                'gMk':
                    Log.AddText('g Mark=' + Format(xRec.Mark()));
                'gCK':
                    Log.AddText('g CurrentKey=' + xRec.CurrentKey());
                'sFG':
                    xRec.FilterGroup(2);
                'sFG0':
                    begin xRec.FilterGroup(2); xRec.SetRange(FldA, 'FA'); xRec.FilterGroup(0); end;
                'sMO':
                    xRec.MarkedOnly(true);
                'sAsc':
                    xRec.Ascending(false);
                'sSV':
                    xRec.SetView('SORTING(FldA) WHERE(FldA=CONST(FA))');
                'sMk':
                    xRec.Mark(true);
                'sMkR':
                    begin xRec.Mark(true); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); xRec.MarkedOnly(true); Log.AddText('m n=' + Format(xRec.Count()) + ' rn=' + Format(Rec.Count())); end;
                'sClMR':
                    begin xRec.Mark(true); xRec.ClearMarks(); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); end;
                'sClM':
                    xRec.ClearMarks();
                'sSRF':
                    xRec.SetRecFilter();
                'sCFi':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilter(FldA, Other.FldA); end;
                'sCFo':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilter(FldA, xRec.FldA); end;
                'sCFs':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilters(Other); end;
                'sCFx':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilters(xRec); end;
                'sChC':
                    xRec.ChangeCompany(CompanyName());
                'GetHit':
                    if xRec.Get('S') then;
                'GetMiss':
                    if xRec.Get('NOPE') then;
                'GetHitW':
                    begin if xRec.Get('S') then; xRec.FldC := 'TW'; end;
                'GetMissW':
                    begin if xRec.Get('NOPE') then; xRec.FldC := 'TW'; end;
                'Inner':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); end;
                'InnerW':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); xRec.FldC := 'TW'; end;
                'CopyRec':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'CopyO0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other); end;
                'CopyO1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other); end;
                'CopyO3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other); end;
                'CopyT0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other, true); end;
                'CopyT1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other, true); end;
                'CopyT3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other, true); end;
                'CopyS':
                    begin xRec.Copy(OtherS); end;
                'CopyST':
                    begin xRec.Copy(OtherS, true); end;
            end;
            Log.Site('E.BI+', Rec, xRec);
        end;
    end;

    trigger OnInsert()
    var
        V: Variant;
        RR: RecordRef;
        FR: FieldRef;
        Act: Text;
        Other: Record "REC XOpBuf Row" temporary;
        OtherS: Record "REC XOpBuf Row";
        Inner: Record "REC XOpBuf Inner";
    begin
        Log.Site('E.I', Rec, xRec);
        Act := Log.ActAt('E.I');
        if Act <> '' then begin
            case Act of
                'VOrig':
                    begin V := xRec; Log.KeepV(V); end;
                'VWrit':
                    begin xRec.FldC := 'TW'; V := xRec; Log.KeepV(V); end;
                'VThenW':
                    begin V := xRec; Log.KeepV(V); xRec.FldC := 'TW'; end;
                'ROrig':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RThenW':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); xRec.FldC := 'TW'; end;
                'FOrig':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FThenW':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); xRec.FldC := 'TW'; end;
                'C':
                    xRec.FldC := 'TW';
                'Init':
                    xRec.Init();
                'Filter':
                    xRec.SetRange(FldA, 'FA');
                'FilterC':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'ProcC':
                    Rec.WProcC();
                'ProcInit':
                    Rec.WProcInit();
                'ProcFilter':
                    Rec.WProcFilter();
                'VarC':
                    Helper.VarC(xRec);
                'VarInit':
                    Helper.VarInit(xRec);
                'VarFilter':
                    Helper.VarFilter(xRec);
                'gFG':
                    Log.AddText('g FilterGroup=' + Format(xRec.FilterGroup()));
                'gMO':
                    Log.AddText('g MarkedOnly=' + Format(xRec.MarkedOnly()));
                'gAsc':
                    Log.AddText('g Ascending=' + Format(xRec.Ascending()));
                'gSV':
                    Log.AddText('g GetView=' + xRec.GetView());
                'gF':
                    Log.AddText('g GetFilter=' + xRec.GetFilter(FldA));
                'gHF':
                    Log.AddText('g HasFilter=' + Format(xRec.HasFilter()));
                'gMk':
                    Log.AddText('g Mark=' + Format(xRec.Mark()));
                'gCK':
                    Log.AddText('g CurrentKey=' + xRec.CurrentKey());
                'sFG':
                    xRec.FilterGroup(2);
                'sFG0':
                    begin xRec.FilterGroup(2); xRec.SetRange(FldA, 'FA'); xRec.FilterGroup(0); end;
                'sMO':
                    xRec.MarkedOnly(true);
                'sAsc':
                    xRec.Ascending(false);
                'sSV':
                    xRec.SetView('SORTING(FldA) WHERE(FldA=CONST(FA))');
                'sMk':
                    xRec.Mark(true);
                'sMkR':
                    begin xRec.Mark(true); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); xRec.MarkedOnly(true); Log.AddText('m n=' + Format(xRec.Count()) + ' rn=' + Format(Rec.Count())); end;
                'sClMR':
                    begin xRec.Mark(true); xRec.ClearMarks(); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); end;
                'sClM':
                    xRec.ClearMarks();
                'sSRF':
                    xRec.SetRecFilter();
                'sCFi':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilter(FldA, Other.FldA); end;
                'sCFo':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilter(FldA, xRec.FldA); end;
                'sCFs':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilters(Other); end;
                'sCFx':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilters(xRec); end;
                'sChC':
                    xRec.ChangeCompany(CompanyName());
                'GetHit':
                    if xRec.Get('S') then;
                'GetMiss':
                    if xRec.Get('NOPE') then;
                'GetHitW':
                    begin if xRec.Get('S') then; xRec.FldC := 'TW'; end;
                'GetMissW':
                    begin if xRec.Get('NOPE') then; xRec.FldC := 'TW'; end;
                'Inner':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); end;
                'InnerW':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); xRec.FldC := 'TW'; end;
                'CopyRec':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'CopyO0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other); end;
                'CopyO1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other); end;
                'CopyO3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other); end;
                'CopyT0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other, true); end;
                'CopyT1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other, true); end;
                'CopyT3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other, true); end;
                'CopyS':
                    begin xRec.Copy(OtherS); end;
                'CopyST':
                    begin xRec.Copy(OtherS, true); end;
            end;
            Log.Site('E.I+', Rec, xRec);
        end;
    end;

    trigger OnAfterInsert()
    var
        V: Variant;
        RR: RecordRef;
        FR: FieldRef;
        Act: Text;
        Other: Record "REC XOpBuf Row" temporary;
        OtherS: Record "REC XOpBuf Row";
        Inner: Record "REC XOpBuf Inner";
    begin
        Log.Site('E.AI', Rec, xRec);
        Act := Log.ActAt('E.AI');
        if Act <> '' then begin
            case Act of
                'VOrig':
                    begin V := xRec; Log.KeepV(V); end;
                'VWrit':
                    begin xRec.FldC := 'TW'; V := xRec; Log.KeepV(V); end;
                'VThenW':
                    begin V := xRec; Log.KeepV(V); xRec.FldC := 'TW'; end;
                'ROrig':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RThenW':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); xRec.FldC := 'TW'; end;
                'FOrig':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FThenW':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); xRec.FldC := 'TW'; end;
                'C':
                    xRec.FldC := 'TW';
                'Init':
                    xRec.Init();
                'Filter':
                    xRec.SetRange(FldA, 'FA');
                'FilterC':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'ProcC':
                    Rec.WProcC();
                'ProcInit':
                    Rec.WProcInit();
                'ProcFilter':
                    Rec.WProcFilter();
                'VarC':
                    Helper.VarC(xRec);
                'VarInit':
                    Helper.VarInit(xRec);
                'VarFilter':
                    Helper.VarFilter(xRec);
                'gFG':
                    Log.AddText('g FilterGroup=' + Format(xRec.FilterGroup()));
                'gMO':
                    Log.AddText('g MarkedOnly=' + Format(xRec.MarkedOnly()));
                'gAsc':
                    Log.AddText('g Ascending=' + Format(xRec.Ascending()));
                'gSV':
                    Log.AddText('g GetView=' + xRec.GetView());
                'gF':
                    Log.AddText('g GetFilter=' + xRec.GetFilter(FldA));
                'gHF':
                    Log.AddText('g HasFilter=' + Format(xRec.HasFilter()));
                'gMk':
                    Log.AddText('g Mark=' + Format(xRec.Mark()));
                'gCK':
                    Log.AddText('g CurrentKey=' + xRec.CurrentKey());
                'sFG':
                    xRec.FilterGroup(2);
                'sFG0':
                    begin xRec.FilterGroup(2); xRec.SetRange(FldA, 'FA'); xRec.FilterGroup(0); end;
                'sMO':
                    xRec.MarkedOnly(true);
                'sAsc':
                    xRec.Ascending(false);
                'sSV':
                    xRec.SetView('SORTING(FldA) WHERE(FldA=CONST(FA))');
                'sMk':
                    xRec.Mark(true);
                'sMkR':
                    begin xRec.Mark(true); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); xRec.MarkedOnly(true); Log.AddText('m n=' + Format(xRec.Count()) + ' rn=' + Format(Rec.Count())); end;
                'sClMR':
                    begin xRec.Mark(true); xRec.ClearMarks(); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); end;
                'sClM':
                    xRec.ClearMarks();
                'sSRF':
                    xRec.SetRecFilter();
                'sCFi':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilter(FldA, Other.FldA); end;
                'sCFo':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilter(FldA, xRec.FldA); end;
                'sCFs':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilters(Other); end;
                'sCFx':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilters(xRec); end;
                'sChC':
                    xRec.ChangeCompany(CompanyName());
                'GetHit':
                    if xRec.Get('S') then;
                'GetMiss':
                    if xRec.Get('NOPE') then;
                'GetHitW':
                    begin if xRec.Get('S') then; xRec.FldC := 'TW'; end;
                'GetMissW':
                    begin if xRec.Get('NOPE') then; xRec.FldC := 'TW'; end;
                'Inner':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); end;
                'InnerW':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); xRec.FldC := 'TW'; end;
                'CopyRec':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'CopyO0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other); end;
                'CopyO1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other); end;
                'CopyO3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other); end;
                'CopyT0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other, true); end;
                'CopyT1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other, true); end;
                'CopyT3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other, true); end;
                'CopyS':
                    begin xRec.Copy(OtherS); end;
                'CopyST':
                    begin xRec.Copy(OtherS, true); end;
            end;
            Log.Site('E.AI+', Rec, xRec);
        end;
    end;

    trigger OnBeforeDelete()
    var
        V: Variant;
        RR: RecordRef;
        FR: FieldRef;
        Act: Text;
        Other: Record "REC XOpBuf Row" temporary;
        OtherS: Record "REC XOpBuf Row";
        Inner: Record "REC XOpBuf Inner";
    begin
        Log.Site('E.BD', Rec, xRec);
        Act := Log.ActAt('E.BD');
        if Act <> '' then begin
            case Act of
                'VOrig':
                    begin V := xRec; Log.KeepV(V); end;
                'VWrit':
                    begin xRec.FldC := 'TW'; V := xRec; Log.KeepV(V); end;
                'VThenW':
                    begin V := xRec; Log.KeepV(V); xRec.FldC := 'TW'; end;
                'ROrig':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RThenW':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); xRec.FldC := 'TW'; end;
                'FOrig':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FThenW':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); xRec.FldC := 'TW'; end;
                'C':
                    xRec.FldC := 'TW';
                'Init':
                    xRec.Init();
                'Filter':
                    xRec.SetRange(FldA, 'FA');
                'FilterC':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'ProcC':
                    Rec.WProcC();
                'ProcInit':
                    Rec.WProcInit();
                'ProcFilter':
                    Rec.WProcFilter();
                'VarC':
                    Helper.VarC(xRec);
                'VarInit':
                    Helper.VarInit(xRec);
                'VarFilter':
                    Helper.VarFilter(xRec);
                'gFG':
                    Log.AddText('g FilterGroup=' + Format(xRec.FilterGroup()));
                'gMO':
                    Log.AddText('g MarkedOnly=' + Format(xRec.MarkedOnly()));
                'gAsc':
                    Log.AddText('g Ascending=' + Format(xRec.Ascending()));
                'gSV':
                    Log.AddText('g GetView=' + xRec.GetView());
                'gF':
                    Log.AddText('g GetFilter=' + xRec.GetFilter(FldA));
                'gHF':
                    Log.AddText('g HasFilter=' + Format(xRec.HasFilter()));
                'gMk':
                    Log.AddText('g Mark=' + Format(xRec.Mark()));
                'gCK':
                    Log.AddText('g CurrentKey=' + xRec.CurrentKey());
                'sFG':
                    xRec.FilterGroup(2);
                'sFG0':
                    begin xRec.FilterGroup(2); xRec.SetRange(FldA, 'FA'); xRec.FilterGroup(0); end;
                'sMO':
                    xRec.MarkedOnly(true);
                'sAsc':
                    xRec.Ascending(false);
                'sSV':
                    xRec.SetView('SORTING(FldA) WHERE(FldA=CONST(FA))');
                'sMk':
                    xRec.Mark(true);
                'sMkR':
                    begin xRec.Mark(true); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); xRec.MarkedOnly(true); Log.AddText('m n=' + Format(xRec.Count()) + ' rn=' + Format(Rec.Count())); end;
                'sClMR':
                    begin xRec.Mark(true); xRec.ClearMarks(); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); end;
                'sClM':
                    xRec.ClearMarks();
                'sSRF':
                    xRec.SetRecFilter();
                'sCFi':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilter(FldA, Other.FldA); end;
                'sCFo':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilter(FldA, xRec.FldA); end;
                'sCFs':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilters(Other); end;
                'sCFx':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilters(xRec); end;
                'sChC':
                    xRec.ChangeCompany(CompanyName());
                'GetHit':
                    if xRec.Get('S') then;
                'GetMiss':
                    if xRec.Get('NOPE') then;
                'GetHitW':
                    begin if xRec.Get('S') then; xRec.FldC := 'TW'; end;
                'GetMissW':
                    begin if xRec.Get('NOPE') then; xRec.FldC := 'TW'; end;
                'Inner':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); end;
                'InnerW':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); xRec.FldC := 'TW'; end;
                'CopyRec':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'CopyO0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other); end;
                'CopyO1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other); end;
                'CopyO3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other); end;
                'CopyT0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other, true); end;
                'CopyT1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other, true); end;
                'CopyT3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other, true); end;
                'CopyS':
                    begin xRec.Copy(OtherS); end;
                'CopyST':
                    begin xRec.Copy(OtherS, true); end;
            end;
            Log.Site('E.BD+', Rec, xRec);
        end;
    end;

    trigger OnDelete()
    var
        V: Variant;
        RR: RecordRef;
        FR: FieldRef;
        Act: Text;
        Other: Record "REC XOpBuf Row" temporary;
        OtherS: Record "REC XOpBuf Row";
        Inner: Record "REC XOpBuf Inner";
    begin
        Log.Site('E.D', Rec, xRec);
        Act := Log.ActAt('E.D');
        if Act <> '' then begin
            case Act of
                'VOrig':
                    begin V := xRec; Log.KeepV(V); end;
                'VWrit':
                    begin xRec.FldC := 'TW'; V := xRec; Log.KeepV(V); end;
                'VThenW':
                    begin V := xRec; Log.KeepV(V); xRec.FldC := 'TW'; end;
                'ROrig':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RThenW':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); xRec.FldC := 'TW'; end;
                'FOrig':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FThenW':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); xRec.FldC := 'TW'; end;
                'C':
                    xRec.FldC := 'TW';
                'Init':
                    xRec.Init();
                'Filter':
                    xRec.SetRange(FldA, 'FA');
                'FilterC':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'ProcC':
                    Rec.WProcC();
                'ProcInit':
                    Rec.WProcInit();
                'ProcFilter':
                    Rec.WProcFilter();
                'VarC':
                    Helper.VarC(xRec);
                'VarInit':
                    Helper.VarInit(xRec);
                'VarFilter':
                    Helper.VarFilter(xRec);
                'gFG':
                    Log.AddText('g FilterGroup=' + Format(xRec.FilterGroup()));
                'gMO':
                    Log.AddText('g MarkedOnly=' + Format(xRec.MarkedOnly()));
                'gAsc':
                    Log.AddText('g Ascending=' + Format(xRec.Ascending()));
                'gSV':
                    Log.AddText('g GetView=' + xRec.GetView());
                'gF':
                    Log.AddText('g GetFilter=' + xRec.GetFilter(FldA));
                'gHF':
                    Log.AddText('g HasFilter=' + Format(xRec.HasFilter()));
                'gMk':
                    Log.AddText('g Mark=' + Format(xRec.Mark()));
                'gCK':
                    Log.AddText('g CurrentKey=' + xRec.CurrentKey());
                'sFG':
                    xRec.FilterGroup(2);
                'sFG0':
                    begin xRec.FilterGroup(2); xRec.SetRange(FldA, 'FA'); xRec.FilterGroup(0); end;
                'sMO':
                    xRec.MarkedOnly(true);
                'sAsc':
                    xRec.Ascending(false);
                'sSV':
                    xRec.SetView('SORTING(FldA) WHERE(FldA=CONST(FA))');
                'sMk':
                    xRec.Mark(true);
                'sMkR':
                    begin xRec.Mark(true); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); xRec.MarkedOnly(true); Log.AddText('m n=' + Format(xRec.Count()) + ' rn=' + Format(Rec.Count())); end;
                'sClMR':
                    begin xRec.Mark(true); xRec.ClearMarks(); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); end;
                'sClM':
                    xRec.ClearMarks();
                'sSRF':
                    xRec.SetRecFilter();
                'sCFi':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilter(FldA, Other.FldA); end;
                'sCFo':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilter(FldA, xRec.FldA); end;
                'sCFs':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilters(Other); end;
                'sCFx':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilters(xRec); end;
                'sChC':
                    xRec.ChangeCompany(CompanyName());
                'GetHit':
                    if xRec.Get('S') then;
                'GetMiss':
                    if xRec.Get('NOPE') then;
                'GetHitW':
                    begin if xRec.Get('S') then; xRec.FldC := 'TW'; end;
                'GetMissW':
                    begin if xRec.Get('NOPE') then; xRec.FldC := 'TW'; end;
                'Inner':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); end;
                'InnerW':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); xRec.FldC := 'TW'; end;
                'CopyRec':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'CopyO0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other); end;
                'CopyO1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other); end;
                'CopyO3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other); end;
                'CopyT0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other, true); end;
                'CopyT1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other, true); end;
                'CopyT3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other, true); end;
                'CopyS':
                    begin xRec.Copy(OtherS); end;
                'CopyST':
                    begin xRec.Copy(OtherS, true); end;
            end;
            Log.Site('E.D+', Rec, xRec);
        end;
    end;

    trigger OnAfterDelete()
    var
        V: Variant;
        RR: RecordRef;
        FR: FieldRef;
        Act: Text;
        Other: Record "REC XOpBuf Row" temporary;
        OtherS: Record "REC XOpBuf Row";
        Inner: Record "REC XOpBuf Inner";
    begin
        Log.Site('E.AD', Rec, xRec);
        Act := Log.ActAt('E.AD');
        if Act <> '' then begin
            case Act of
                'VOrig':
                    begin V := xRec; Log.KeepV(V); end;
                'VWrit':
                    begin xRec.FldC := 'TW'; V := xRec; Log.KeepV(V); end;
                'VThenW':
                    begin V := xRec; Log.KeepV(V); xRec.FldC := 'TW'; end;
                'ROrig':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RThenW':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); xRec.FldC := 'TW'; end;
                'FOrig':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FThenW':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); xRec.FldC := 'TW'; end;
                'C':
                    xRec.FldC := 'TW';
                'Init':
                    xRec.Init();
                'Filter':
                    xRec.SetRange(FldA, 'FA');
                'FilterC':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'ProcC':
                    Rec.WProcC();
                'ProcInit':
                    Rec.WProcInit();
                'ProcFilter':
                    Rec.WProcFilter();
                'VarC':
                    Helper.VarC(xRec);
                'VarInit':
                    Helper.VarInit(xRec);
                'VarFilter':
                    Helper.VarFilter(xRec);
                'gFG':
                    Log.AddText('g FilterGroup=' + Format(xRec.FilterGroup()));
                'gMO':
                    Log.AddText('g MarkedOnly=' + Format(xRec.MarkedOnly()));
                'gAsc':
                    Log.AddText('g Ascending=' + Format(xRec.Ascending()));
                'gSV':
                    Log.AddText('g GetView=' + xRec.GetView());
                'gF':
                    Log.AddText('g GetFilter=' + xRec.GetFilter(FldA));
                'gHF':
                    Log.AddText('g HasFilter=' + Format(xRec.HasFilter()));
                'gMk':
                    Log.AddText('g Mark=' + Format(xRec.Mark()));
                'gCK':
                    Log.AddText('g CurrentKey=' + xRec.CurrentKey());
                'sFG':
                    xRec.FilterGroup(2);
                'sFG0':
                    begin xRec.FilterGroup(2); xRec.SetRange(FldA, 'FA'); xRec.FilterGroup(0); end;
                'sMO':
                    xRec.MarkedOnly(true);
                'sAsc':
                    xRec.Ascending(false);
                'sSV':
                    xRec.SetView('SORTING(FldA) WHERE(FldA=CONST(FA))');
                'sMk':
                    xRec.Mark(true);
                'sMkR':
                    begin xRec.Mark(true); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); xRec.MarkedOnly(true); Log.AddText('m n=' + Format(xRec.Count()) + ' rn=' + Format(Rec.Count())); end;
                'sClMR':
                    begin xRec.Mark(true); xRec.ClearMarks(); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); end;
                'sClM':
                    xRec.ClearMarks();
                'sSRF':
                    xRec.SetRecFilter();
                'sCFi':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilter(FldA, Other.FldA); end;
                'sCFo':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilter(FldA, xRec.FldA); end;
                'sCFs':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilters(Other); end;
                'sCFx':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilters(xRec); end;
                'sChC':
                    xRec.ChangeCompany(CompanyName());
                'GetHit':
                    if xRec.Get('S') then;
                'GetMiss':
                    if xRec.Get('NOPE') then;
                'GetHitW':
                    begin if xRec.Get('S') then; xRec.FldC := 'TW'; end;
                'GetMissW':
                    begin if xRec.Get('NOPE') then; xRec.FldC := 'TW'; end;
                'Inner':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); end;
                'InnerW':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); xRec.FldC := 'TW'; end;
                'CopyRec':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'CopyO0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other); end;
                'CopyO1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other); end;
                'CopyO3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other); end;
                'CopyT0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other, true); end;
                'CopyT1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other, true); end;
                'CopyT3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other, true); end;
                'CopyS':
                    begin xRec.Copy(OtherS); end;
                'CopyST':
                    begin xRec.Copy(OtherS, true); end;
            end;
            Log.Site('E.AD+', Rec, xRec);
        end;
    end;

    trigger OnBeforeRename()
    var
        V: Variant;
        RR: RecordRef;
        FR: FieldRef;
        Act: Text;
        Other: Record "REC XOpBuf Row" temporary;
        OtherS: Record "REC XOpBuf Row";
        Inner: Record "REC XOpBuf Inner";
    begin
        Log.Site('E.BR', Rec, xRec);
        Act := Log.ActAt('E.BR');
        if Act <> '' then begin
            case Act of
                'VOrig':
                    begin V := xRec; Log.KeepV(V); end;
                'VWrit':
                    begin xRec.FldC := 'TW'; V := xRec; Log.KeepV(V); end;
                'VThenW':
                    begin V := xRec; Log.KeepV(V); xRec.FldC := 'TW'; end;
                'ROrig':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RThenW':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); xRec.FldC := 'TW'; end;
                'FOrig':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FThenW':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); xRec.FldC := 'TW'; end;
                'C':
                    xRec.FldC := 'TW';
                'Init':
                    xRec.Init();
                'Filter':
                    xRec.SetRange(FldA, 'FA');
                'FilterC':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'ProcC':
                    Rec.WProcC();
                'ProcInit':
                    Rec.WProcInit();
                'ProcFilter':
                    Rec.WProcFilter();
                'VarC':
                    Helper.VarC(xRec);
                'VarInit':
                    Helper.VarInit(xRec);
                'VarFilter':
                    Helper.VarFilter(xRec);
                'gFG':
                    Log.AddText('g FilterGroup=' + Format(xRec.FilterGroup()));
                'gMO':
                    Log.AddText('g MarkedOnly=' + Format(xRec.MarkedOnly()));
                'gAsc':
                    Log.AddText('g Ascending=' + Format(xRec.Ascending()));
                'gSV':
                    Log.AddText('g GetView=' + xRec.GetView());
                'gF':
                    Log.AddText('g GetFilter=' + xRec.GetFilter(FldA));
                'gHF':
                    Log.AddText('g HasFilter=' + Format(xRec.HasFilter()));
                'gMk':
                    Log.AddText('g Mark=' + Format(xRec.Mark()));
                'gCK':
                    Log.AddText('g CurrentKey=' + xRec.CurrentKey());
                'sFG':
                    xRec.FilterGroup(2);
                'sFG0':
                    begin xRec.FilterGroup(2); xRec.SetRange(FldA, 'FA'); xRec.FilterGroup(0); end;
                'sMO':
                    xRec.MarkedOnly(true);
                'sAsc':
                    xRec.Ascending(false);
                'sSV':
                    xRec.SetView('SORTING(FldA) WHERE(FldA=CONST(FA))');
                'sMk':
                    xRec.Mark(true);
                'sMkR':
                    begin xRec.Mark(true); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); xRec.MarkedOnly(true); Log.AddText('m n=' + Format(xRec.Count()) + ' rn=' + Format(Rec.Count())); end;
                'sClMR':
                    begin xRec.Mark(true); xRec.ClearMarks(); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); end;
                'sClM':
                    xRec.ClearMarks();
                'sSRF':
                    xRec.SetRecFilter();
                'sCFi':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilter(FldA, Other.FldA); end;
                'sCFo':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilter(FldA, xRec.FldA); end;
                'sCFs':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilters(Other); end;
                'sCFx':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilters(xRec); end;
                'sChC':
                    xRec.ChangeCompany(CompanyName());
                'GetHit':
                    if xRec.Get('S') then;
                'GetMiss':
                    if xRec.Get('NOPE') then;
                'GetHitW':
                    begin if xRec.Get('S') then; xRec.FldC := 'TW'; end;
                'GetMissW':
                    begin if xRec.Get('NOPE') then; xRec.FldC := 'TW'; end;
                'Inner':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); end;
                'InnerW':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); xRec.FldC := 'TW'; end;
                'CopyRec':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'CopyO0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other); end;
                'CopyO1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other); end;
                'CopyO3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other); end;
                'CopyT0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other, true); end;
                'CopyT1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other, true); end;
                'CopyT3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other, true); end;
                'CopyS':
                    begin xRec.Copy(OtherS); end;
                'CopyST':
                    begin xRec.Copy(OtherS, true); end;
            end;
            Log.Site('E.BR+', Rec, xRec);
        end;
    end;

    trigger OnRename()
    var
        V: Variant;
        RR: RecordRef;
        FR: FieldRef;
        Act: Text;
        Other: Record "REC XOpBuf Row" temporary;
        OtherS: Record "REC XOpBuf Row";
        Inner: Record "REC XOpBuf Inner";
    begin
        Log.Site('E.R', Rec, xRec);
        Act := Log.ActAt('E.R');
        if Act <> '' then begin
            case Act of
                'VOrig':
                    begin V := xRec; Log.KeepV(V); end;
                'VWrit':
                    begin xRec.FldC := 'TW'; V := xRec; Log.KeepV(V); end;
                'VThenW':
                    begin V := xRec; Log.KeepV(V); xRec.FldC := 'TW'; end;
                'ROrig':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RThenW':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); xRec.FldC := 'TW'; end;
                'FOrig':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FThenW':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); xRec.FldC := 'TW'; end;
                'C':
                    xRec.FldC := 'TW';
                'Init':
                    xRec.Init();
                'Filter':
                    xRec.SetRange(FldA, 'FA');
                'FilterC':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'ProcC':
                    Rec.WProcC();
                'ProcInit':
                    Rec.WProcInit();
                'ProcFilter':
                    Rec.WProcFilter();
                'VarC':
                    Helper.VarC(xRec);
                'VarInit':
                    Helper.VarInit(xRec);
                'VarFilter':
                    Helper.VarFilter(xRec);
                'gFG':
                    Log.AddText('g FilterGroup=' + Format(xRec.FilterGroup()));
                'gMO':
                    Log.AddText('g MarkedOnly=' + Format(xRec.MarkedOnly()));
                'gAsc':
                    Log.AddText('g Ascending=' + Format(xRec.Ascending()));
                'gSV':
                    Log.AddText('g GetView=' + xRec.GetView());
                'gF':
                    Log.AddText('g GetFilter=' + xRec.GetFilter(FldA));
                'gHF':
                    Log.AddText('g HasFilter=' + Format(xRec.HasFilter()));
                'gMk':
                    Log.AddText('g Mark=' + Format(xRec.Mark()));
                'gCK':
                    Log.AddText('g CurrentKey=' + xRec.CurrentKey());
                'sFG':
                    xRec.FilterGroup(2);
                'sFG0':
                    begin xRec.FilterGroup(2); xRec.SetRange(FldA, 'FA'); xRec.FilterGroup(0); end;
                'sMO':
                    xRec.MarkedOnly(true);
                'sAsc':
                    xRec.Ascending(false);
                'sSV':
                    xRec.SetView('SORTING(FldA) WHERE(FldA=CONST(FA))');
                'sMk':
                    xRec.Mark(true);
                'sMkR':
                    begin xRec.Mark(true); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); xRec.MarkedOnly(true); Log.AddText('m n=' + Format(xRec.Count()) + ' rn=' + Format(Rec.Count())); end;
                'sClMR':
                    begin xRec.Mark(true); xRec.ClearMarks(); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); end;
                'sClM':
                    xRec.ClearMarks();
                'sSRF':
                    xRec.SetRecFilter();
                'sCFi':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilter(FldA, Other.FldA); end;
                'sCFo':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilter(FldA, xRec.FldA); end;
                'sCFs':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilters(Other); end;
                'sCFx':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilters(xRec); end;
                'sChC':
                    xRec.ChangeCompany(CompanyName());
                'GetHit':
                    if xRec.Get('S') then;
                'GetMiss':
                    if xRec.Get('NOPE') then;
                'GetHitW':
                    begin if xRec.Get('S') then; xRec.FldC := 'TW'; end;
                'GetMissW':
                    begin if xRec.Get('NOPE') then; xRec.FldC := 'TW'; end;
                'Inner':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); end;
                'InnerW':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); xRec.FldC := 'TW'; end;
                'CopyRec':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'CopyO0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other); end;
                'CopyO1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other); end;
                'CopyO3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other); end;
                'CopyT0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other, true); end;
                'CopyT1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other, true); end;
                'CopyT3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other, true); end;
                'CopyS':
                    begin xRec.Copy(OtherS); end;
                'CopyST':
                    begin xRec.Copy(OtherS, true); end;
            end;
            Log.Site('E.R+', Rec, xRec);
        end;
    end;

    trigger OnAfterRename()
    var
        V: Variant;
        RR: RecordRef;
        FR: FieldRef;
        Act: Text;
        Other: Record "REC XOpBuf Row" temporary;
        OtherS: Record "REC XOpBuf Row";
        Inner: Record "REC XOpBuf Inner";
    begin
        Log.Site('E.AR', Rec, xRec);
        Act := Log.ActAt('E.AR');
        if Act <> '' then begin
            case Act of
                'VOrig':
                    begin V := xRec; Log.KeepV(V); end;
                'VWrit':
                    begin xRec.FldC := 'TW'; V := xRec; Log.KeepV(V); end;
                'VThenW':
                    begin V := xRec; Log.KeepV(V); xRec.FldC := 'TW'; end;
                'ROrig':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RThenW':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); xRec.FldC := 'TW'; end;
                'FOrig':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FThenW':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); xRec.FldC := 'TW'; end;
                'C':
                    xRec.FldC := 'TW';
                'Init':
                    xRec.Init();
                'Filter':
                    xRec.SetRange(FldA, 'FA');
                'FilterC':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'ProcC':
                    Rec.WProcC();
                'ProcInit':
                    Rec.WProcInit();
                'ProcFilter':
                    Rec.WProcFilter();
                'VarC':
                    Helper.VarC(xRec);
                'VarInit':
                    Helper.VarInit(xRec);
                'VarFilter':
                    Helper.VarFilter(xRec);
                'gFG':
                    Log.AddText('g FilterGroup=' + Format(xRec.FilterGroup()));
                'gMO':
                    Log.AddText('g MarkedOnly=' + Format(xRec.MarkedOnly()));
                'gAsc':
                    Log.AddText('g Ascending=' + Format(xRec.Ascending()));
                'gSV':
                    Log.AddText('g GetView=' + xRec.GetView());
                'gF':
                    Log.AddText('g GetFilter=' + xRec.GetFilter(FldA));
                'gHF':
                    Log.AddText('g HasFilter=' + Format(xRec.HasFilter()));
                'gMk':
                    Log.AddText('g Mark=' + Format(xRec.Mark()));
                'gCK':
                    Log.AddText('g CurrentKey=' + xRec.CurrentKey());
                'sFG':
                    xRec.FilterGroup(2);
                'sFG0':
                    begin xRec.FilterGroup(2); xRec.SetRange(FldA, 'FA'); xRec.FilterGroup(0); end;
                'sMO':
                    xRec.MarkedOnly(true);
                'sAsc':
                    xRec.Ascending(false);
                'sSV':
                    xRec.SetView('SORTING(FldA) WHERE(FldA=CONST(FA))');
                'sMk':
                    xRec.Mark(true);
                'sMkR':
                    begin xRec.Mark(true); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); xRec.MarkedOnly(true); Log.AddText('m n=' + Format(xRec.Count()) + ' rn=' + Format(Rec.Count())); end;
                'sClMR':
                    begin xRec.Mark(true); xRec.ClearMarks(); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); end;
                'sClM':
                    xRec.ClearMarks();
                'sSRF':
                    xRec.SetRecFilter();
                'sCFi':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilter(FldA, Other.FldA); end;
                'sCFo':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilter(FldA, xRec.FldA); end;
                'sCFs':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilters(Other); end;
                'sCFx':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilters(xRec); end;
                'sChC':
                    xRec.ChangeCompany(CompanyName());
                'GetHit':
                    if xRec.Get('S') then;
                'GetMiss':
                    if xRec.Get('NOPE') then;
                'GetHitW':
                    begin if xRec.Get('S') then; xRec.FldC := 'TW'; end;
                'GetMissW':
                    begin if xRec.Get('NOPE') then; xRec.FldC := 'TW'; end;
                'Inner':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); end;
                'InnerW':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); xRec.FldC := 'TW'; end;
                'CopyRec':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'CopyO0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other); end;
                'CopyO1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other); end;
                'CopyO3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other); end;
                'CopyT0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other, true); end;
                'CopyT1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other, true); end;
                'CopyT3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other, true); end;
                'CopyS':
                    begin xRec.Copy(OtherS); end;
                'CopyST':
                    begin xRec.Copy(OtherS, true); end;
            end;
            Log.Site('E.AR+', Rec, xRec);
        end;
    end;

}

table 84902 "REC XOpBuf Inner"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; K; Code[10]) { }
        field(2; FldC; Code[10]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

tableextension 84903 "REC XOpBuf Inner Ext" extends "REC XOpBuf Inner"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "REC XOpBuf Log";
    begin
        Log.AddText('IN xRec.Get(X)=' + Format(xRec.Get('X')));
        Log.AddText('IN xRec.Get(I)=' + Format(xRec.Get('I')));
        Log.AddText('IN xRec.FldC=' + xRec.FldC);
    end;
}

// MED 1: a table with four extensions of one app, code in three
table 84904 "REC XOpBuf Multi"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; K; Code[10]) { }
        field(2; FldC; Code[10]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
    trigger OnInsert()
    var
        Log: Codeunit "REC XOpBuf Log";
    begin
        Log.Site2('M.T.I', xRec);
        if Log.GetAct() = 'TableWrites' then begin
            xRec.FldC := 'TW';
            Log.Site2('M.T.I+', xRec);
        end;
    end;
}

tableextension 84905 "REC XOpBuf Multi A" extends "REC XOpBuf Multi"
{
    trigger OnInsert()
    var
        Log: Codeunit "REC XOpBuf Log";
        V: Variant;
    begin
        Log.Site2('M.A.I', xRec);
        if Log.GetAct() = 'ExtAWrites' then begin
            xRec.FldC := 'XA';
            Log.Site2('M.A.I+', xRec);
        end;
        V := xRec;
        Log.AddText('M.A.I var=' + Log.FmtM(V));
    end;
}

tableextension 84906 "REC XOpBuf Multi B" extends "REC XOpBuf Multi"
{
    fields { field(84906; ExtB; Integer) { } }
}

tableextension 84907 "REC XOpBuf Multi C" extends "REC XOpBuf Multi"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "REC XOpBuf Log";
    begin
        Log.Site2('M.C.BI', xRec);
    end;

    trigger OnInsert()
    var
        Log: Codeunit "REC XOpBuf Log";
        V: Variant;
    begin
        Log.Site2('M.C.I', xRec);
        V := xRec;
        Log.AddText('M.C.I var=' + Log.FmtM(V));
    end;
}

tableextension 84908 "REC XOpBuf Multi D" extends "REC XOpBuf Multi"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "REC XOpBuf Log";
        V: Variant;
    begin
        Log.Site2('M.D.AI', xRec);
        V := xRec;
        Log.AddText('M.D.AI var=' + Log.FmtM(V));
    end;
}

codeunit 84909 "REC XOpBuf Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        Acts: Dictionary of [Text, Text];
        KeptV: Variant;
        KeptRef: RecordRef;
        KeptField: FieldRef;
        HasV: Boolean;
        HasRef: Boolean;
        HasField: Boolean;
        CountOn: Boolean;
        Act2: Text;

    procedure Reset()
    begin
        Clear(Lines);
        Clear(Acts);
        Clear(KeptV);
        HasV := false;
        HasRef := false;
        HasField := false;
        CountOn := false;
        Act2 := '';
    end;

    procedure SetAct(Site: Text; Action: Text)
    begin
        Acts.Set(Site, Action);
    end;

    procedure ActAt(Site: Text): Text
    begin
        if Acts.ContainsKey(Site) then
            exit(Acts.Get(Site));
        exit('');
    end;

    procedure SetAct2(A: Text)
    begin
        Act2 := A;
    end;

    procedure GetAct(): Text
    begin
        exit(Act2);
    end;

    procedure SetCountOn()
    begin
        CountOn := true;
    end;

    procedure KeepV(V: Variant)
    begin
        KeptV := V;
        HasV := true;
    end;

    procedure KeepRef(R: RecordRef)
    begin
        KeptRef := R;
        HasRef := true;
    end;

    procedure KeepField(F: FieldRef)
    begin
        KeptField := F;
        HasField := true;
    end;

    procedure ReadKept(SiteName: Text)
    var
        RR: RecordRef;
    begin
        if HasV then begin
            RR.GetTable(KeptV);
            Lines.Add(SiteName + ' kept.V K=' + Format(RR.Field(1).Value) + ' C=' + Format(RR.Field(4).Value));
        end;
        if HasRef then
            Lines.Add(SiteName + ' kept.R K=' + Format(KeptRef.Field(1).Value) + ' C=' + Format(KeptRef.Field(4).Value));
        if HasField then
            Lines.Add(SiteName + ' kept.F C=' + Format(KeptField.Value));
    end;

    procedure Site(SiteName: Text; var R: Record "REC XOpBuf Row"; var X: Record "REC XOpBuf Row")
    var
        L: Text;
    begin
        L := SiteName + ' r=' + Fmt(R) + ' x=' + Fmt(X);
        if CountOn then
            L += ' xn=' + Format(X.Count()) + ' xtmp=' + Format(X.IsTemporary());
        Lines.Add(L);
        ReadKept(SiteName);
    end;

    procedure Site2(SiteName: Text; var X: Record "REC XOpBuf Multi")
    begin
        Lines.Add(SiteName + ' x=' + X.K + '|' + X.FldC);
    end;

    procedure FmtM(V: Variant): Text
    var
        RR: RecordRef;
    begin
        RR.GetTable(V);
        exit(Format(RR.Field(1).Value) + '|' + Format(RR.Field(2).Value));
    end;

    procedure AddText(Value: Text)
    begin
        Lines.Add(Value);
    end;

    procedure Count(): Integer
    begin
        exit(Lines.Count());
    end;

    procedure Line(Index: Integer): Text
    begin
        exit(Lines.Get(Index));
    end;

    procedure Fmt(var X: Record "REC XOpBuf Row") Result: Text
    begin
        Result := X.K + '|' + X.FldA + '|' + Format(X.FldB) + '|' + X.FldC;
        if X.DecF <> 0 then
            Result += ' Dec=' + Format(X.DecF);
        if X.GetFilters() <> '' then
            Result += ' f=' + X.GetFilters();
        if X.CurrentKey() <> 'K' then
            Result += ' ck=' + X.CurrentKey();
        if X.FilterGroup() <> 0 then
            Result += ' fg=' + Format(X.FilterGroup());
        if X.MarkedOnly() then
            Result += ' mo';
        if not X.Ascending() then
            Result += ' desc';
    end;
}

codeunit 84910 "REC XOpBuf Helper"
{
    procedure VarC(var X: Record "REC XOpBuf Row")
    begin
        X.FldC := 'HW';
    end;

    procedure VarInit(var X: Record "REC XOpBuf Row")
    begin
        X.Init();
    end;

    procedure VarFilter(var X: Record "REC XOpBuf Row")
    begin
        X.SetRange(FldA, 'FA');
        X.FldC := 'HW';
    end;

    procedure Fill(var T: Record "REC XOpBuf Row" temporary; N: Integer)
    var
        i: Integer;
    begin
        T.Reset();
        T.DeleteAll(false);
        for i := 1 to N do begin
            T.Init();
            T.K := 'O' + Format(i);
            T.FldA := 'OA';
            T.FldB := 100 + i;
            T.FldC := 'OC' + Format(i);
            T.Insert(false);
        end;
        if N > 0 then
            T.FindFirst();
    end;
}

codeunit 84911 "REC XOpBuf Subs"
{
    EventSubscriberInstance = Manual;

    var
        Log: Codeunit "REC XOpBuf Log";
        Helper: Codeunit "REC XOpBuf Helper";

    [EventSubscriber(ObjectType::Table, Database::"REC XOpBuf Row", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnAfterRename(var Rec: Record "REC XOpBuf Row"; var xRec: Record "REC XOpBuf Row"; RunTrigger: Boolean)
    var
        V: Variant;
        RR: RecordRef;
        FR: FieldRef;
        Act: Text;
        Other: Record "REC XOpBuf Row" temporary;
        OtherS: Record "REC XOpBuf Row";
        Inner: Record "REC XOpBuf Inner";
    begin
        Log.Site('S.AR', Rec, xRec);
        Act := Log.ActAt('S.AR');
        if Act <> '' then begin
            case Act of
                'VOrig':
                    begin V := xRec; Log.KeepV(V); end;
                'VWrit':
                    begin xRec.FldC := 'TW'; V := xRec; Log.KeepV(V); end;
                'VThenW':
                    begin V := xRec; Log.KeepV(V); xRec.FldC := 'TW'; end;
                'ROrig':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); Log.KeepRef(RR); end;
                'RThenW':
                    begin RR.GetTable(xRec); Log.KeepRef(RR); xRec.FldC := 'TW'; end;
                'FOrig':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FWrit':
                    begin xRec.FldC := 'TW'; RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); end;
                'FThenW':
                    begin RR.GetTable(xRec); FR := RR.Field(4); Log.KeepField(FR); xRec.FldC := 'TW'; end;
                'C':
                    xRec.FldC := 'TW';
                'Init':
                    xRec.Init();
                'Filter':
                    xRec.SetRange(FldA, 'FA');
                'FilterC':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'ProcC':
                    Rec.WProcC();
                'ProcInit':
                    Rec.WProcInit();
                'ProcFilter':
                    Rec.WProcFilter();
                'VarC':
                    Helper.VarC(xRec);
                'VarInit':
                    Helper.VarInit(xRec);
                'VarFilter':
                    Helper.VarFilter(xRec);
                'gFG':
                    Log.AddText('g FilterGroup=' + Format(xRec.FilterGroup()));
                'gMO':
                    Log.AddText('g MarkedOnly=' + Format(xRec.MarkedOnly()));
                'gAsc':
                    Log.AddText('g Ascending=' + Format(xRec.Ascending()));
                'gSV':
                    Log.AddText('g GetView=' + xRec.GetView());
                'gF':
                    Log.AddText('g GetFilter=' + xRec.GetFilter(FldA));
                'gHF':
                    Log.AddText('g HasFilter=' + Format(xRec.HasFilter()));
                'gMk':
                    Log.AddText('g Mark=' + Format(xRec.Mark()));
                'gCK':
                    Log.AddText('g CurrentKey=' + xRec.CurrentKey());
                'sFG':
                    xRec.FilterGroup(2);
                'sFG0':
                    begin xRec.FilterGroup(2); xRec.SetRange(FldA, 'FA'); xRec.FilterGroup(0); end;
                'sMO':
                    xRec.MarkedOnly(true);
                'sAsc':
                    xRec.Ascending(false);
                'sSV':
                    xRec.SetView('SORTING(FldA) WHERE(FldA=CONST(FA))');
                'sMk':
                    xRec.Mark(true);
                'sMkR':
                    begin xRec.Mark(true); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); xRec.MarkedOnly(true); Log.AddText('m n=' + Format(xRec.Count()) + ' rn=' + Format(Rec.Count())); end;
                'sClMR':
                    begin xRec.Mark(true); xRec.ClearMarks(); Log.AddText('m Mark=' + Format(xRec.Mark()) + ' RecMark=' + Format(Rec.Mark())); end;
                'sClM':
                    xRec.ClearMarks();
                'sSRF':
                    xRec.SetRecFilter();
                'sCFi':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilter(FldA, Other.FldA); end;
                'sCFo':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilter(FldA, xRec.FldA); end;
                'sCFs':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); xRec.CopyFilters(Other); end;
                'sCFx':
                    begin Helper.Fill(Other, 2); Other.SetRange(FldA, 'OA'); Other.CopyFilters(xRec); end;
                'sChC':
                    xRec.ChangeCompany(CompanyName());
                'GetHit':
                    if xRec.Get('S') then;
                'GetMiss':
                    if xRec.Get('NOPE') then;
                'GetHitW':
                    begin if xRec.Get('S') then; xRec.FldC := 'TW'; end;
                'GetMissW':
                    begin if xRec.Get('NOPE') then; xRec.FldC := 'TW'; end;
                'Inner':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); end;
                'InnerW':
                    begin Inner.Init(); Inner.K := 'I'; Inner.Insert(true); xRec.FldC := 'TW'; end;
                'CopyRec':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'CopyO0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other); end;
                'CopyO1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other); end;
                'CopyO3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other); end;
                'CopyT0':
                    begin Helper.Fill(Other, 0); xRec.Copy(Other, true); end;
                'CopyT1':
                    begin Helper.Fill(Other, 1); xRec.Copy(Other, true); end;
                'CopyT3':
                    begin Helper.Fill(Other, 3); xRec.Copy(Other, true); end;
                'CopyS':
                    begin xRec.Copy(OtherS); end;
                'CopyST':
                    begin xRec.Copy(OtherS, true); end;
            end;
            Log.Site('S.AR+', Rec, xRec);
        end;
    end;
}
