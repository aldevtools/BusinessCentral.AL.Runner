codeunit 50120 "Nbr Sbi Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "Nbr Sbi Log";

    [Test]
    procedure PurchaseReopen_EightOnce()
    var
        Header: Record "Purchase Header";
        Release: Codeunit "Release Purchase Document";
    begin
        Log.Start();
        Release.Reopen(Header);
        Check(Log.Take());
    end;

    [Test]
    procedure SalesReopen_EightOnce()
    var
        Header: Record "Sales Header";
        Release: Codeunit "Release Sales Document";
    begin
        Log.Start();
        Release.Reopen(Header);
        Check(Log.Take());
    end;

    [Test]
    procedure FormatAddressAfter_EightOnce()
    var
        FormatAddress: Codeunit "Format Address";
        Address: array[8] of Text[100];
    begin
        Log.Start();
        FormatAddress.FormatAddr(Address, 'Name', '', '', 'Street', '', 'City', '1', '', '');
        Check(Log.Take());
    end;

    [Test]
    procedure UnitOfMeasure_EightOnce()
    var
        Item: Record Item;
        Management: Codeunit "Unit of Measure Management";
    begin
        Item."No." := 'NBRSBI';
        Log.Start();
        Management.GetQtyPerUnitOfMeasure(Item, '');
        Check(Log.Take());
    end;

    [Test]
    procedure FormatDocumentSalesPerson_EightOnce()
    var
        Person: Record "Salesperson/Purchaser";
        FormatDocument: Codeunit "Format Document";
        PersonText: Text[50];
    begin
        Log.Start();
        FormatDocument.SetSalesPerson(Person, '', PersonText);
        Check(Log.Take());
    end;

    local procedure Check(Calls: Text)
    begin
        if Calls <> 'IFF;NFF;ITF;NTF;IFT;NFT;ITT;NTT;' then
            Error('calls: %1', Calls);
    end;
}
