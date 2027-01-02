// Subscribers to events of Base Application codeunits, by object id (I) and by name (N), with the four pairs of
// SkipOnMissingLicense and SkipOnMissingPermission. Written from the highest id to the lowest.

codeunit 50100 "Nbr Sbi Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        Listening: Boolean;

    procedure Start()
    begin
        Entries := '';
        Listening := true;
    end;

    procedure Add(Entry: Text)
    begin
        if Listening then
            Entries += Entry + ';';
    end;

    procedure Take(): Text
    begin
        Listening := false;
        exit(Entries);
    end;
}

codeunit 50108 "Nbr Sbi Name TT"
{
    var
        Log: Codeunit "Nbr Sbi Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Release Purchase Document", 'OnBeforeReopenPurchaseDoc', '', true, true)]
    local procedure Purchase()
    begin
        Log.Add('NTT');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Release Sales Document", 'OnBeforeReopenSalesDoc', '', true, true)]
    local procedure Sales()
    begin
        Log.Add('NTT');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Format Address", 'OnAfterFormatAddress', '', true, true)]
    local procedure Address()
    begin
        Log.Add('NTT');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Unit of Measure Management", 'OnBeforeGetQtyPerUnitOfMeasure', '', true, true)]
    local procedure Uom()
    begin
        Log.Add('NTT');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Format Document", 'OnBeforeSetSalesPerson', '', true, true)]
    local procedure Person()
    begin
        Log.Add('NTT');
    end;
}

codeunit 50107 "Nbr Sbi Id TT"
{
    var
        Log: Codeunit "Nbr Sbi Log";

    [EventSubscriber(ObjectType::Codeunit, 415, 'OnBeforeReopenPurchaseDoc', '', true, true)]
    local procedure Purchase()
    begin
        Log.Add('ITT');
    end;

    [EventSubscriber(ObjectType::Codeunit, 414, 'OnBeforeReopenSalesDoc', '', true, true)]
    local procedure Sales()
    begin
        Log.Add('ITT');
    end;

    [EventSubscriber(ObjectType::Codeunit, 365, 'OnAfterFormatAddress', '', true, true)]
    local procedure Address()
    begin
        Log.Add('ITT');
    end;

    [EventSubscriber(ObjectType::Codeunit, 5402, 'OnBeforeGetQtyPerUnitOfMeasure', '', true, true)]
    local procedure Uom()
    begin
        Log.Add('ITT');
    end;

    [EventSubscriber(ObjectType::Codeunit, 368, 'OnBeforeSetSalesPerson', '', true, true)]
    local procedure Person()
    begin
        Log.Add('ITT');
    end;
}

codeunit 50106 "Nbr Sbi Name FT"
{
    var
        Log: Codeunit "Nbr Sbi Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Release Purchase Document", 'OnBeforeReopenPurchaseDoc', '', false, true)]
    local procedure Purchase()
    begin
        Log.Add('NFT');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Release Sales Document", 'OnBeforeReopenSalesDoc', '', false, true)]
    local procedure Sales()
    begin
        Log.Add('NFT');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Format Address", 'OnAfterFormatAddress', '', false, true)]
    local procedure Address()
    begin
        Log.Add('NFT');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Unit of Measure Management", 'OnBeforeGetQtyPerUnitOfMeasure', '', false, true)]
    local procedure Uom()
    begin
        Log.Add('NFT');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Format Document", 'OnBeforeSetSalesPerson', '', false, true)]
    local procedure Person()
    begin
        Log.Add('NFT');
    end;
}

codeunit 50105 "Nbr Sbi Id FT"
{
    var
        Log: Codeunit "Nbr Sbi Log";

    [EventSubscriber(ObjectType::Codeunit, 415, 'OnBeforeReopenPurchaseDoc', '', false, true)]
    local procedure Purchase()
    begin
        Log.Add('IFT');
    end;

    [EventSubscriber(ObjectType::Codeunit, 414, 'OnBeforeReopenSalesDoc', '', false, true)]
    local procedure Sales()
    begin
        Log.Add('IFT');
    end;

    [EventSubscriber(ObjectType::Codeunit, 365, 'OnAfterFormatAddress', '', false, true)]
    local procedure Address()
    begin
        Log.Add('IFT');
    end;

    [EventSubscriber(ObjectType::Codeunit, 5402, 'OnBeforeGetQtyPerUnitOfMeasure', '', false, true)]
    local procedure Uom()
    begin
        Log.Add('IFT');
    end;

    [EventSubscriber(ObjectType::Codeunit, 368, 'OnBeforeSetSalesPerson', '', false, true)]
    local procedure Person()
    begin
        Log.Add('IFT');
    end;
}

codeunit 50104 "Nbr Sbi Name TF"
{
    var
        Log: Codeunit "Nbr Sbi Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Release Purchase Document", 'OnBeforeReopenPurchaseDoc', '', true, false)]
    local procedure Purchase()
    begin
        Log.Add('NTF');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Release Sales Document", 'OnBeforeReopenSalesDoc', '', true, false)]
    local procedure Sales()
    begin
        Log.Add('NTF');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Format Address", 'OnAfterFormatAddress', '', true, false)]
    local procedure Address()
    begin
        Log.Add('NTF');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Unit of Measure Management", 'OnBeforeGetQtyPerUnitOfMeasure', '', true, false)]
    local procedure Uom()
    begin
        Log.Add('NTF');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Format Document", 'OnBeforeSetSalesPerson', '', true, false)]
    local procedure Person()
    begin
        Log.Add('NTF');
    end;
}

codeunit 50103 "Nbr Sbi Id TF"
{
    var
        Log: Codeunit "Nbr Sbi Log";

    [EventSubscriber(ObjectType::Codeunit, 415, 'OnBeforeReopenPurchaseDoc', '', true, false)]
    local procedure Purchase()
    begin
        Log.Add('ITF');
    end;

    [EventSubscriber(ObjectType::Codeunit, 414, 'OnBeforeReopenSalesDoc', '', true, false)]
    local procedure Sales()
    begin
        Log.Add('ITF');
    end;

    [EventSubscriber(ObjectType::Codeunit, 365, 'OnAfterFormatAddress', '', true, false)]
    local procedure Address()
    begin
        Log.Add('ITF');
    end;

    [EventSubscriber(ObjectType::Codeunit, 5402, 'OnBeforeGetQtyPerUnitOfMeasure', '', true, false)]
    local procedure Uom()
    begin
        Log.Add('ITF');
    end;

    [EventSubscriber(ObjectType::Codeunit, 368, 'OnBeforeSetSalesPerson', '', true, false)]
    local procedure Person()
    begin
        Log.Add('ITF');
    end;
}

codeunit 50102 "Nbr Sbi Name FF"
{
    var
        Log: Codeunit "Nbr Sbi Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Release Purchase Document", 'OnBeforeReopenPurchaseDoc', '', false, false)]
    local procedure Purchase()
    begin
        Log.Add('NFF');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Release Sales Document", 'OnBeforeReopenSalesDoc', '', false, false)]
    local procedure Sales()
    begin
        Log.Add('NFF');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Format Address", 'OnAfterFormatAddress', '', false, false)]
    local procedure Address()
    begin
        Log.Add('NFF');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Unit of Measure Management", 'OnBeforeGetQtyPerUnitOfMeasure', '', false, false)]
    local procedure Uom()
    begin
        Log.Add('NFF');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Format Document", 'OnBeforeSetSalesPerson', '', false, false)]
    local procedure Person()
    begin
        Log.Add('NFF');
    end;
}

codeunit 50101 "Nbr Sbi Id FF"
{
    var
        Log: Codeunit "Nbr Sbi Log";

    [EventSubscriber(ObjectType::Codeunit, 415, 'OnBeforeReopenPurchaseDoc', '', false, false)]
    local procedure Purchase()
    begin
        Log.Add('IFF');
    end;

    [EventSubscriber(ObjectType::Codeunit, 414, 'OnBeforeReopenSalesDoc', '', false, false)]
    local procedure Sales()
    begin
        Log.Add('IFF');
    end;

    [EventSubscriber(ObjectType::Codeunit, 365, 'OnAfterFormatAddress', '', false, false)]
    local procedure Address()
    begin
        Log.Add('IFF');
    end;

    [EventSubscriber(ObjectType::Codeunit, 5402, 'OnBeforeGetQtyPerUnitOfMeasure', '', false, false)]
    local procedure Uom()
    begin
        Log.Add('IFF');
    end;

    [EventSubscriber(ObjectType::Codeunit, 368, 'OnBeforeSetSalesPerson', '', false, false)]
    local procedure Person()
    begin
        Log.Add('IFF');
    end;
}
