table 79900 "CSN Row"
{
    fields { field(1; No; Integer) { } }
    keys { key(PK; No) { } }
}

codeunit 79901 "CSN Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnPing()
    begin
    end;
}

codeunit 79902 "CSN Store"
{
    EventSubscriberInstance = Manual;

    var
        TempRow: Record "CSN Row" temporary;

    procedure Fill()
    begin
        TempRow.No := TempRow.Count() + 1;
        TempRow.Insert();
    end;

    procedure Rows(): Integer
    begin
        exit(TempRow.Count());
    end;

    procedure Share(var Outer: Record "CSN Row" temporary)
    begin
        Outer.Copy(TempRow, true);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CSN Publisher", 'OnPing', '', false, false)]
    local procedure OnPing()
    begin
        Fill();
    end;
}

codeunit 79903 "CSN Table No Owner"
{
    TableNo = "CSN Row";

    var
        Store: Codeunit "CSN Store";

    trigger OnRun()
    begin
        Store.Fill();
        ClearAll();
        Rec.No := Store.Rows();
    end;

    procedure Share(var Outer: Codeunit "CSN Store")
    begin
        Outer := Store;
    end;

    procedure FillAndClear(Bind: Boolean): Text
    var
        Before: Integer;
    begin
        Store.Fill();
        if Bind then
            BindSubscription(Store);
        Before := Store.Rows();
        ClearAll();
        exit(Format(Before) + '>' + Format(Store.Rows()));
    end;
}

codeunit 79904 "CSN Byte Store"
{
    var
        Counter: Integer;
        Raw: Byte;

    procedure Bump(): Integer
    begin
        Counter += 1;
        exit(Counter);
    end;

    procedure Value(): Integer
    begin
        exit(Counter);
    end;
}

codeunit 79905 "CSN Owner"
{
    var
        Store: Codeunit "CSN Store";
        Unknown: Codeunit "CSN Byte Store";

    procedure TempShared(): Text
    var
        Outer: Record "CSN Row" temporary;
    begin
        Store.Fill();
        Store.Share(Outer);
        ClearAll();
        exit(Format(Outer.Count()) + ':' + Format(Store.Rows()));
    end;

    procedure UnknownKind(var Outer: Codeunit "CSN Byte Store"): Text
    begin
        Unknown.Bump();
        Outer := Unknown;
        ClearAll();
        exit(Format(Outer.Value()));
    end;
}

report 79906 "CSN Every Row"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "CSN Row")
        {
            trigger OnAfterGetRecord()
            begin
                Calls += 1;
                if Calls = 6 then
                    Error('stopped');
                ClearAll();
            end;
        }
    }

    var
        Calls: Integer;
}
