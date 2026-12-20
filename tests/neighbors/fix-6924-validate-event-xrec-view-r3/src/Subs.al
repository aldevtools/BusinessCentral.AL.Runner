codeunit 89402 "XS Subs A"
{
    var
        L: Codeunit "XS Log";

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnBeforeValidateEvent', 'FAn', false, false)]
    local procedure BFAn(var Rec: Record "XS Row")
    begin
        Rec.ReadX('B0');
        if L.Arm() = 'B' then
            case L.Proc() of
                'RC':
                    Rec.StoreRc();
                'NM':
                    Rec.StoreNm();
                'VW':
                    Rec.ViewX();
            end;
        Rec.ReadX('B1');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnBeforeValidateEvent', 'FAt', false, false)]
    local procedure BFAt(var Rec: Record "XS Row")
    begin
        Rec.ReadX('B0');
        if L.Arm() = 'B' then
            case L.Proc() of
                'RC':
                    Rec.StoreRc();
                'NM':
                    Rec.StoreNm();
                'VW':
                    Rec.ViewX();
            end;
        Rec.ReadX('B1');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'FAn', false, false)]
    local procedure AFAn(var Rec: Record "XS Row")
    begin
        Rec.ReadX('A0');
        if L.Arm() = 'A' then
            case L.Proc() of
                'RC':
                    Rec.StoreRc();
                'NM':
                    Rec.StoreNm();
                'VW':
                    Rec.ViewX();
            end;
        Rec.ReadX('A1');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'FAt', false, false)]
    local procedure AFAt(var Rec: Record "XS Row")
    begin
        Rec.ReadX('A0');
        if L.Arm() = 'A' then
            case L.Proc() of
                'RC':
                    Rec.StoreRc();
                'NM':
                    Rec.StoreNm();
                'VW':
                    Rec.ViewX();
            end;
        Rec.ReadX('A1');
    end;
}

codeunit 89403 "XS Subs B"
{
    SingleInstance = true;
    var
        L: Codeunit "XS Log";

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnBeforeValidateEvent', 'FBn', false, false)]
    local procedure BFBn(var Rec: Record "XS Row")
    begin
        Rec.ReadX('B0');
        if L.Arm() = 'B' then
            case L.Proc() of
                'RC':
                    Rec.StoreRc();
                'NM':
                    Rec.StoreNm();
                'VW':
                    Rec.ViewX();
            end;
        Rec.ReadX('B1');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnBeforeValidateEvent', 'FBt', false, false)]
    local procedure BFBt(var Rec: Record "XS Row")
    begin
        Rec.ReadX('B0');
        if L.Arm() = 'B' then
            case L.Proc() of
                'RC':
                    Rec.StoreRc();
                'NM':
                    Rec.StoreNm();
                'VW':
                    Rec.ViewX();
            end;
        Rec.ReadX('B1');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'FBn', false, false)]
    local procedure AFBn(var Rec: Record "XS Row")
    begin
        Rec.ReadX('A0');
        if L.Arm() = 'A' then
            case L.Proc() of
                'RC':
                    Rec.StoreRc();
                'NM':
                    Rec.StoreNm();
                'VW':
                    Rec.ViewX();
            end;
        Rec.ReadX('A1');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'FBt', false, false)]
    local procedure AFBt(var Rec: Record "XS Row")
    begin
        Rec.ReadX('A0');
        if L.Arm() = 'A' then
            case L.Proc() of
                'RC':
                    Rec.StoreRc();
                'NM':
                    Rec.StoreNm();
                'VW':
                    Rec.ViewX();
            end;
        Rec.ReadX('A1');
    end;
}

codeunit 89404 "XS Subs C"
{
    var
        L: Codeunit "XS Log";

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnBeforeValidateEvent', 'FCn', false, false)]
    local procedure BFCn(var Rec: Record "XS Row"; var xRec: Record "XS Row")
    begin
        Rec.ReadX('B0');
        if L.Arm() = 'B' then
            case L.Proc() of
                'RC':
                    Rec.StoreRc();
                'NM':
                    Rec.StoreNm();
                'VW':
                    Rec.ViewX();
            end;
        Rec.ReadX('B1');
        L.Put('Bx {' + xRec.Snap() + '}');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnBeforeValidateEvent', 'FCt', false, false)]
    local procedure BFCt(var Rec: Record "XS Row"; var xRec: Record "XS Row")
    begin
        Rec.ReadX('B0');
        if L.Arm() = 'B' then
            case L.Proc() of
                'RC':
                    Rec.StoreRc();
                'NM':
                    Rec.StoreNm();
                'VW':
                    Rec.ViewX();
            end;
        Rec.ReadX('B1');
        L.Put('Bx {' + xRec.Snap() + '}');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'FCn', false, false)]
    local procedure AFCn(var Rec: Record "XS Row"; var xRec: Record "XS Row")
    begin
        Rec.ReadX('A0');
        if L.Arm() = 'A' then
            case L.Proc() of
                'RC':
                    Rec.StoreRc();
                'NM':
                    Rec.StoreNm();
                'VW':
                    Rec.ViewX();
            end;
        Rec.ReadX('A1');
        L.Put('Ax {' + xRec.Snap() + '}');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'FCt', false, false)]
    local procedure AFCt(var Rec: Record "XS Row"; var xRec: Record "XS Row")
    begin
        Rec.ReadX('A0');
        if L.Arm() = 'A' then
            case L.Proc() of
                'RC':
                    Rec.StoreRc();
                'NM':
                    Rec.StoreNm();
                'VW':
                    Rec.ViewX();
            end;
        Rec.ReadX('A1');
        L.Put('Ax {' + xRec.Snap() + '}');
    end;
}

codeunit 89405 "XS Subs D"
{
    var
        L: Codeunit "XS Log";

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnBeforeValidateEvent', 'FDn', false, false)]
    local procedure BFDn(var Rec: Record "XS Row"; var xRec: Record "XS Row"; CurrFieldNo: Integer)
    begin
        Rec.ReadX('B0');
        if L.Arm() = 'B' then
            case L.Proc() of
                'RC':
                    Rec.StoreRc();
                'NM':
                    Rec.StoreNm();
                'VW':
                    Rec.ViewX();
            end;
        Rec.ReadX('B1');
        L.Put('Bx {' + xRec.Snap() + '}');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnBeforeValidateEvent', 'FDt', false, false)]
    local procedure BFDt(var Rec: Record "XS Row"; var xRec: Record "XS Row"; CurrFieldNo: Integer)
    begin
        Rec.ReadX('B0');
        if L.Arm() = 'B' then
            case L.Proc() of
                'RC':
                    Rec.StoreRc();
                'NM':
                    Rec.StoreNm();
                'VW':
                    Rec.ViewX();
            end;
        Rec.ReadX('B1');
        L.Put('Bx {' + xRec.Snap() + '}');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'FDn', false, false)]
    local procedure AFDn(var Rec: Record "XS Row"; var xRec: Record "XS Row"; CurrFieldNo: Integer)
    begin
        Rec.ReadX('A0');
        if L.Arm() = 'A' then
            case L.Proc() of
                'RC':
                    Rec.StoreRc();
                'NM':
                    Rec.StoreNm();
                'VW':
                    Rec.ViewX();
            end;
        Rec.ReadX('A1');
        L.Put('Ax {' + xRec.Snap() + '}');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'FDt', false, false)]
    local procedure AFDt(var Rec: Record "XS Row"; var xRec: Record "XS Row"; CurrFieldNo: Integer)
    begin
        Rec.ReadX('A0');
        if L.Arm() = 'A' then
            case L.Proc() of
                'RC':
                    Rec.StoreRc();
                'NM':
                    Rec.StoreNm();
                'VW':
                    Rec.ViewX();
            end;
        Rec.ReadX('A1');
        L.Put('Ax {' + xRec.Snap() + '}');
    end;
}

codeunit 89406 "XS Subs R"
{
    var
        L: Codeunit "XS Log";

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'N1', false, false)]
    local procedure RAN1(var Rec: Record "XS Row")
    begin
        Rec.ReadX('RAN1');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'N2', false, false)]
    local procedure RAN2(var Rec: Record "XS Row")
    begin
        Rec.ReadX('RAN2');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'NB1', false, false)]
    local procedure RANB1(var Rec: Record "XS Row")
    begin
        Rec.ReadX('RANB1');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'NB2', false, false)]
    local procedure RANB2(var Rec: Record "XS Row")
    begin
        Rec.ReadX('RANB2');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'NT1', false, false)]
    local procedure RANT1(var Rec: Record "XS Row")
    begin
        Rec.ReadX('RANT1');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'NT2', false, false)]
    local procedure RANT2(var Rec: Record "XS Row")
    begin
        Rec.ReadX('RANT2');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'NF1', false, false)]
    local procedure RANF1(var Rec: Record "XS Row")
    begin
        Rec.ReadX('RANF1');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'NF2', false, false)]
    local procedure RANF2(var Rec: Record "XS Row")
    begin
        Rec.ReadX('RANF2');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'TyB', false, false)]
    local procedure RATyB(var Rec: Record "XS Row")
    begin
        Rec.ReadX('RATyB');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'TyT', false, false)]
    local procedure RATyT(var Rec: Record "XS Row")
    begin
        Rec.ReadX('RATyT');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'TyF', false, false)]
    local procedure RATyF(var Rec: Record "XS Row")
    begin
        Rec.ReadX('RATyF');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'E1', false, false)]
    local procedure RAE1(var Rec: Record "XS Row")
    begin
        Rec.ReadX('RAE1');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'E2', false, false)]
    local procedure RAE2(var Rec: Record "XS Row")
    begin
        Rec.ReadX('RAE2');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnAfterValidateEvent', 'E3', false, false)]
    local procedure RAE3(var Rec: Record "XS Row")
    begin
        Rec.ReadX('RAE3');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnBeforeValidateEvent', 'N1', false, false)]
    local procedure RBN1(var Rec: Record "XS Row")
    begin
        Rec.ReadX('RBN1');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnBeforeValidateEvent', 'E1', false, false)]
    local procedure RBE1(var Rec: Record "XS Row")
    begin
        Rec.ReadX('RBE1');
    end;

    [EventSubscriber(ObjectType::Table, Database::"XS Row", 'OnBeforeValidateEvent', 'E2', false, false)]
    local procedure RBE2(var Rec: Record "XS Row")
    begin
        Rec.ReadX('RBE2');
    end;
}
