// Round 2 of the review: one transfer of each source (Record, RecordRef, Variant of each) after FindSet(true), BC 28.5.
interface "NB Xfer Reader"
{
    procedure TRec(X: Record "NB Row"): Text;
    procedure TRef(X: RecordRef): Text;
    procedure TAny(X: Variant): Text;
    procedure TRecVar(var X: Record "NB Row"): Text;
    procedure TRefVar(var X: RecordRef): Text;
    procedure TAnyVar(var X: Variant): Text;
}

codeunit 50105 "NB Xfer Impl" implements "NB Xfer Reader"
{
    procedure TRec(X: Record "NB Row"): Text
    begin
        exit(Format(X.ReadIsolation()));
    end;

    procedure TRef(X: RecordRef): Text
    begin
        exit(Format(X.ReadIsolation()));
    end;

    procedure TAny(X: Variant): Text
    var
        Ref2: RecordRef;
        Obs: Text;
    begin
        if X.IsRecordRef() then begin
            Ref2 := X;
            Obs := Format(Ref2.ReadIsolation());
        end else begin
            Ref2.GetTable(X);
            Obs := Format(Ref2.ReadIsolation());
        end;
        exit(Obs);
    end;

    procedure TRecVar(var X: Record "NB Row"): Text
    begin
        exit(Format(X.ReadIsolation()));
    end;

    procedure TRefVar(var X: RecordRef): Text
    begin
        exit(Format(X.ReadIsolation()));
    end;

    procedure TAnyVar(var X: Variant): Text
    var
        Ref2: RecordRef;
        Obs: Text;
    begin
        if X.IsRecordRef() then begin
            Ref2 := X;
            Obs := Format(Ref2.ReadIsolation());
        end else begin
            Ref2.GetTable(X);
            Obs := Format(Ref2.ReadIsolation());
        end;
        exit(Obs);
    end;

}

codeunit 50106 "NB Xfer Pub"
{
    [IntegrationEvent(false, false)]
    procedure OnRec(X: Record "NB Row"; var Obs: Text)
    begin
        
    end;

    [IntegrationEvent(false, false)]
    procedure OnRef(X: RecordRef; var Obs: Text)
    begin
        
    end;

    [IntegrationEvent(false, false)]
    procedure OnAny(X: Variant; var Obs: Text)
    begin
        
    end;

    [IntegrationEvent(false, false)]
    procedure OnRecVar(var X: Record "NB Row"; var Obs: Text)
    begin
        
    end;

    [IntegrationEvent(false, false)]
    procedure OnRefVar(var X: RecordRef; var Obs: Text)
    begin
        
    end;

    [IntegrationEvent(false, false)]
    procedure OnAnyVar(var X: Variant; var Obs: Text)
    begin
        
    end;

}

codeunit 50107 "NB Xfer Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Xfer Pub", 'OnRec', '', false, false)]
    local procedure SubOnRec(X: Record "NB Row"; var Obs: Text)
    begin
        Obs := Format(X.ReadIsolation());
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Xfer Pub", 'OnRef', '', false, false)]
    local procedure SubOnRef(X: RecordRef; var Obs: Text)
    begin
        Obs := Format(X.ReadIsolation());
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Xfer Pub", 'OnAny', '', false, false)]
    local procedure SubOnAny(X: Variant; var Obs: Text)
    var
        Ref2: RecordRef;
    begin
        if X.IsRecordRef() then begin
            Ref2 := X;
            Obs := Format(Ref2.ReadIsolation());
        end else begin
            Ref2.GetTable(X);
            Obs := Format(Ref2.ReadIsolation());
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Xfer Pub", 'OnRecVar', '', false, false)]
    local procedure SubOnRecVar(var X: Record "NB Row"; var Obs: Text)
    begin
        Obs := Format(X.ReadIsolation());
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Xfer Pub", 'OnRefVar', '', false, false)]
    local procedure SubOnRefVar(var X: RecordRef; var Obs: Text)
    begin
        Obs := Format(X.ReadIsolation());
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Xfer Pub", 'OnAnyVar', '', false, false)]
    local procedure SubOnAnyVar(var X: Variant; var Obs: Text)
    var
        Ref2: RecordRef;
    begin
        if X.IsRecordRef() then begin
            Ref2 := X;
            Obs := Format(Ref2.ReadIsolation());
        end else begin
            Ref2.GetTable(X);
            Obs := Format(Ref2.ReadIsolation());
        end;
    end;

}

codeunit 50108 "NB Xfer Transfer Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure R_AssignRec()
    var
        R: Record "NB Row";
        X: Record "NB Row";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        X := R;
        Obs := Format(X.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure VRR_AssignRec()
    var
        X: Record "NB Row";
        RecRef: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        X := V;
        Obs := Format(X.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure VRR_AssignRef()
    var
        RecRef: RecordRef;
        Ref2: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Ref2 := V;
        Obs := Format(Ref2.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VRR_AssignVar()
    var
        RecRef: RecordRef;
        Ref2: RecordRef;
        V: Variant;
        V2: Variant;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        V2 := V;
        if V2.IsRecordRef() then begin
            Ref2 := V2;
            Obs := Format(Ref2.ReadIsolation());
        end else begin
            Ref2.GetTable(V2);
            Obs := Format(Ref2.ReadIsolation());
        end;
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VR_ValRec()
    var
        R: Record "NB Row";
        V: Variant;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        Obs := ByRec(V);
        Check(Obs, 'Default');
    end;

    [Test]
    procedure VRR_ValRec()
    var
        RecRef: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Obs := ByRec(V);
        Check(Obs, 'Default');
    end;

    [Test]
    procedure RR_ValRef()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        Obs := ByRef(RecRef);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VRR_ValRef()
    var
        RecRef: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Obs := ByRef(V);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RR_ValVar()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        Obs := ByAny(RecRef);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VRR_ValVar()
    var
        RecRef: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Obs := ByAny(V);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RR_VarRef()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        Obs := VRef(RecRef);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VRR_VarVar()
    var
        RecRef: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Obs := VAny(V);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VR_RetRec()
    var
        R: Record "NB Row";
        V: Variant;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        Obs := Format(RetRecOfAny(V).ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure VRR_RetRec()
    var
        RecRef: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Obs := Format(RetRecOfAny(V).ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure RR_RetRef()
    var
        RecRef: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        Obs := Format(RetRefOfRef(RecRef).ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VRR_RetRef()
    var
        RecRef: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Obs := Format(RetRefOfAny(V).ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RR_RetVar()
    var
        RecRef: RecordRef;
        Ref2: RecordRef;
        V2: Variant;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V2 := RetAnyOfRef(RecRef);
        if V2.IsRecordRef() then begin
            Ref2 := V2;
            Obs := Format(Ref2.ReadIsolation());
        end else begin
            Ref2.GetTable(V2);
            Obs := Format(Ref2.ReadIsolation());
        end;
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VR_RetVar()
    var
        R: Record "NB Row";
        Ref2: RecordRef;
        V: Variant;
        V2: Variant;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        V2 := RetAnyOfAny(V);
        if V2.IsRecordRef() then begin
            Ref2 := V2;
            Obs := Format(Ref2.ReadIsolation());
        end else begin
            Ref2.GetTable(V2);
            Obs := Format(Ref2.ReadIsolation());
        end;
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VRR_RetVar()
    var
        RecRef: RecordRef;
        Ref2: RecordRef;
        V: Variant;
        V2: Variant;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        V2 := RetAnyOfAny(V);
        if V2.IsRecordRef() then begin
            Ref2 := V2;
            Obs := Format(Ref2.ReadIsolation());
        end else begin
            Ref2.GetTable(V2);
            Obs := Format(Ref2.ReadIsolation());
        end;
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure Local_RetRef()
    var
        Ref2: RecordRef;
        Obs: Text;
    begin
        Seed();
        Ref2 := FoundRef();
        Obs := Format(Ref2.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure Local_RetRefDirect()
    var
        Obs: Text;
    begin
        Seed();
        Obs := Format(FoundRef().ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure Local_RetVarRef()
    var
        Ref2: RecordRef;
        V2: Variant;
        Obs: Text;
    begin
        Seed();
        V2 := FoundVarRef();
        if V2.IsRecordRef() then begin
            Ref2 := V2;
            Obs := Format(Ref2.ReadIsolation());
        end else begin
            Ref2.GetTable(V2);
            Obs := Format(Ref2.ReadIsolation());
        end;
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure R_ElemRec()
    var
        R: Record "NB Row";
        Arr: array[2] of Record "NB Row";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Arr[1] := R;
        Obs := Format(Arr[1].ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure VR_ElemRec()
    var
        R: Record "NB Row";
        V: Variant;
        Arr: array[2] of Record "NB Row";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        Arr[1] := V;
        Obs := Format(Arr[1].ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure VRR_ElemRec()
    var
        RecRef: RecordRef;
        V: Variant;
        Arr: array[2] of Record "NB Row";
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Arr[1] := V;
        Obs := Format(Arr[1].ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure RR_ElemRef()
    var
        RecRef: RecordRef;
        RefArr: array[2] of RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        RefArr[1] := RecRef;
        Obs := Format(RefArr[1].ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VRR_ElemRef()
    var
        RecRef: RecordRef;
        V: Variant;
        RefArr: array[2] of RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        RefArr[1] := V;
        Obs := Format(RefArr[1].ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RR_ElemVar()
    var
        RecRef: RecordRef;
        Ref2: RecordRef;
        VArr: array[2] of Variant;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        VArr[1] := RecRef;
        if VArr[1].IsRecordRef() then begin
            Ref2 := VArr[1];
            Obs := Format(Ref2.ReadIsolation());
        end else begin
            Ref2.GetTable(VArr[1]);
            Obs := Format(Ref2.ReadIsolation());
        end;
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VR_ElemVar()
    var
        R: Record "NB Row";
        Ref2: RecordRef;
        V: Variant;
        VArr: array[2] of Variant;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        VArr[1] := V;
        if VArr[1].IsRecordRef() then begin
            Ref2 := VArr[1];
            Obs := Format(Ref2.ReadIsolation());
        end else begin
            Ref2.GetTable(VArr[1]);
            Obs := Format(Ref2.ReadIsolation());
        end;
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VRR_ElemVar()
    var
        RecRef: RecordRef;
        Ref2: RecordRef;
        V: Variant;
        VArr: array[2] of Variant;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        VArr[1] := V;
        if VArr[1].IsRecordRef() then begin
            Ref2 := VArr[1];
            Obs := Format(Ref2.ReadIsolation());
        end else begin
            Ref2.GetTable(VArr[1]);
            Obs := Format(Ref2.ReadIsolation());
        end;
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure R_ElemRecByVal()
    var
        R: Record "NB Row";
        Arr: array[2] of Record "NB Row";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Arr[1] := R;
        Obs := FirstRec(Arr);
        Check(Obs, 'Default');
    end;

    [Test]
    procedure RR_ElemRefByVal()
    var
        RecRef: RecordRef;
        RefArr: array[2] of RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        RefArr[1] := RecRef;
        Obs := FirstRef(RefArr);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RR_ElemVarByVal()
    var
        RecRef: RecordRef;
        VArr: array[2] of Variant;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        VArr[1] := RecRef;
        Obs := FirstAny(VArr);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VR_ElemVarByVal()
    var
        R: Record "NB Row";
        V: Variant;
        VArr: array[2] of Variant;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        VArr[1] := V;
        Obs := FirstAny(VArr);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VRR_ElemVarByVal()
    var
        RecRef: RecordRef;
        V: Variant;
        VArr: array[2] of Variant;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        VArr[1] := V;
        Obs := FirstAny(VArr);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VRR_GetTable()
    var
        RecRef: RecordRef;
        Ref2: RecordRef;
        V: Variant;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Ref2.GetTable(V);
        Obs := Format(Ref2.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VR_CopyRec()
    var
        R: Record "NB Row";
        X: Record "NB Row";
        V: Variant;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        X.Copy(V);
        Obs := Format(X.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RR_CopyRef()
    var
        RecRef: RecordRef;
        Ref2: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        Ref2.Open(Database::"NB Row");
        Ref2.Copy(RecRef);
        Obs := Format(Ref2.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VR_EvRec()
    var
        R: Record "NB Row";
        V: Variant;
        Pub: Codeunit "NB Xfer Pub";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        Pub.OnRec(V, Obs);
        Check(Obs, 'Default');
    end;

    [Test]
    procedure VRR_EvRec()
    var
        RecRef: RecordRef;
        V: Variant;
        Pub: Codeunit "NB Xfer Pub";
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Pub.OnRec(V, Obs);
        Check(Obs, 'Default');
    end;

    [Test]
    procedure RR_EvRef()
    var
        RecRef: RecordRef;
        Pub: Codeunit "NB Xfer Pub";
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        Pub.OnRef(RecRef, Obs);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VRR_EvRef()
    var
        RecRef: RecordRef;
        V: Variant;
        Pub: Codeunit "NB Xfer Pub";
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Pub.OnRef(V, Obs);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RR_EvAny()
    var
        RecRef: RecordRef;
        Pub: Codeunit "NB Xfer Pub";
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        Pub.OnAny(RecRef, Obs);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VRR_EvAny()
    var
        RecRef: RecordRef;
        V: Variant;
        Pub: Codeunit "NB Xfer Pub";
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Pub.OnAny(V, Obs);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RR_EvRefVar()
    var
        RecRef: RecordRef;
        Pub: Codeunit "NB Xfer Pub";
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        Pub.OnRefVar(RecRef, Obs);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VR_EvAnyVar()
    var
        R: Record "NB Row";
        V: Variant;
        Pub: Codeunit "NB Xfer Pub";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        Pub.OnAnyVar(V, Obs);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VRR_EvAnyVar()
    var
        RecRef: RecordRef;
        V: Variant;
        Pub: Codeunit "NB Xfer Pub";
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Pub.OnAnyVar(V, Obs);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure R_IfRec()
    var
        R: Record "NB Row";
        Reader: Interface "NB Xfer Reader";
        Impl: Codeunit "NB Xfer Impl";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Reader := Impl;
        Obs := Reader.TRec(R);
        Check(Obs, 'Default');
    end;

    [Test]
    procedure VR_IfRec()
    var
        R: Record "NB Row";
        V: Variant;
        Reader: Interface "NB Xfer Reader";
        Impl: Codeunit "NB Xfer Impl";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        Reader := Impl;
        Obs := Reader.TRec(V);
        Check(Obs, 'Default');
    end;

    [Test]
    procedure VRR_IfRec()
    var
        RecRef: RecordRef;
        V: Variant;
        Reader: Interface "NB Xfer Reader";
        Impl: Codeunit "NB Xfer Impl";
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Reader := Impl;
        Obs := Reader.TRec(V);
        Check(Obs, 'Default');
    end;

    [Test]
    procedure RR_IfRef()
    var
        RecRef: RecordRef;
        Reader: Interface "NB Xfer Reader";
        Impl: Codeunit "NB Xfer Impl";
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        Reader := Impl;
        Obs := Reader.TRef(RecRef);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VRR_IfRef()
    var
        RecRef: RecordRef;
        V: Variant;
        Reader: Interface "NB Xfer Reader";
        Impl: Codeunit "NB Xfer Impl";
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Reader := Impl;
        Obs := Reader.TRef(V);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure R_IfAny()
    var
        R: Record "NB Row";
        Reader: Interface "NB Xfer Reader";
        Impl: Codeunit "NB Xfer Impl";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Reader := Impl;
        Obs := Reader.TAny(R);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RR_IfAny()
    var
        RecRef: RecordRef;
        Reader: Interface "NB Xfer Reader";
        Impl: Codeunit "NB Xfer Impl";
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        Reader := Impl;
        Obs := Reader.TAny(RecRef);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VR_IfAny()
    var
        R: Record "NB Row";
        V: Variant;
        Reader: Interface "NB Xfer Reader";
        Impl: Codeunit "NB Xfer Impl";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        Reader := Impl;
        Obs := Reader.TAny(V);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VRR_IfAny()
    var
        RecRef: RecordRef;
        V: Variant;
        Reader: Interface "NB Xfer Reader";
        Impl: Codeunit "NB Xfer Impl";
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Reader := Impl;
        Obs := Reader.TAny(V);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure R_IfRecVar()
    var
        R: Record "NB Row";
        Reader: Interface "NB Xfer Reader";
        Impl: Codeunit "NB Xfer Impl";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Reader := Impl;
        Obs := Reader.TRecVar(R);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RR_IfRefVar()
    var
        RecRef: RecordRef;
        Reader: Interface "NB Xfer Reader";
        Impl: Codeunit "NB Xfer Impl";
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        Reader := Impl;
        Obs := Reader.TRefVar(RecRef);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VR_IfAnyVar()
    var
        R: Record "NB Row";
        V: Variant;
        Reader: Interface "NB Xfer Reader";
        Impl: Codeunit "NB Xfer Impl";
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        V := R;
        Reader := Impl;
        Obs := Reader.TAnyVar(V);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure VRR_IfAnyVar()
    var
        RecRef: RecordRef;
        V: Variant;
        Reader: Interface "NB Xfer Reader";
        Impl: Codeunit "NB Xfer Impl";
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        V := RecRef;
        Reader := Impl;
        Obs := Reader.TAnyVar(V);
        Check(Obs, 'UpdLock');
    end;

    local procedure Seed()
    var
        R: Record "NB Row";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 3 do begin
            R.Id := i;
            R.Insert();
        end;
    end;

    local procedure ByRec(X: Record "NB Row"): Text
    begin
        exit(Format(X.ReadIsolation()));
    end;

    local procedure ByRef(X: RecordRef): Text
    begin
        exit(Format(X.ReadIsolation()));
    end;

    local procedure ByAny(X: Variant): Text
    var
        Ref2: RecordRef;
        Obs: Text;
    begin
        if X.IsRecordRef() then begin
            Ref2 := X;
            Obs := Format(Ref2.ReadIsolation());
        end else begin
            Ref2.GetTable(X);
            Obs := Format(Ref2.ReadIsolation());
        end;
        exit(Obs);
    end;

    local procedure VRec(var X: Record "NB Row"): Text
    begin
        exit(Format(X.ReadIsolation()));
    end;

    local procedure VRef(var X: RecordRef): Text
    begin
        exit(Format(X.ReadIsolation()));
    end;

    local procedure VAny(var X: Variant): Text
    var
        Ref2: RecordRef;
        Obs: Text;
    begin
        if X.IsRecordRef() then begin
            Ref2 := X;
            Obs := Format(Ref2.ReadIsolation());
        end else begin
            Ref2.GetTable(X);
            Obs := Format(Ref2.ReadIsolation());
        end;
        exit(Obs);
    end;

    local procedure RetRecOfRec(var X: Record "NB Row"): Record "NB Row"
    begin
        exit(X);
    end;

    local procedure RetAnyOfRec(var X: Record "NB Row"): Variant
    begin
        exit(X);
    end;

    local procedure RetRefOfRef(var X: RecordRef): RecordRef
    begin
        exit(X);
    end;

    local procedure RetAnyOfRef(var X: RecordRef): Variant
    begin
        exit(X);
    end;

    local procedure RetRecOfAny(var X: Variant): Record "NB Row"
    begin
        exit(X);
    end;

    local procedure RetRefOfAny(var X: Variant): RecordRef
    begin
        exit(X);
    end;

    local procedure RetAnyOfAny(var X: Variant): Variant
    begin
        exit(X);
    end;

    local procedure FoundRef(): RecordRef
    var
        X: RecordRef;
    begin
        X.Open(Database::"NB Row");
        X.FindSet(true);
        exit(X);
    end;

    local procedure FoundVarRef(): Variant
    var
        X: RecordRef;
    begin
        X.Open(Database::"NB Row");
        X.FindSet(true);
        exit(X);
    end;

    local procedure FirstRec(A: array[2] of Record "NB Row"): Text
    begin
        exit(Format(A[1].ReadIsolation()));
    end;

    local procedure FirstRef(A: array[2] of RecordRef): Text
    begin
        exit(Format(A[1].ReadIsolation()));
    end;

    local procedure FirstAny(A: array[2] of Variant): Text
    var
        Ref2: RecordRef;
        Obs: Text;
    begin
        if A[1].IsRecordRef() then begin
            Ref2 := A[1];
            Obs := Format(Ref2.ReadIsolation());
        end else begin
            Ref2.GetTable(A[1]);
            Obs := Format(Ref2.ReadIsolation());
        end;
        exit(Obs);
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('OBS {%1} expected {%2}', Actual, Expected);
    end;

}
