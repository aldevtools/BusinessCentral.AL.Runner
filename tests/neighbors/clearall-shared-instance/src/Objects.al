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

codeunit 79920 "CSN Plain Value"
{
    var
        V: Integer;

    procedure Put(N: Integer)
    begin
        V := N;
    end;

    procedure Get(): Integer
    begin
        exit(V);
    end;
}

codeunit 79921 "CSN Child"
{
    var
        Inner: Codeunit "CSN Plain Value";

    procedure Set(var X: Codeunit "CSN Plain Value")
    begin
        Inner := X;
    end;
}

codeunit 79922 "CSN Array Owner"
{
    var
        Arr: array[2] of Codeunit "CSN Child";

    procedure Keep(var X: Codeunit "CSN Plain Value")
    begin
        Arr[1].Set(X);
    end;

    procedure Wipe()
    begin
        ClearAll();
    end;
}

codeunit 79923 "CSN Self"
{
    var
        Me: Codeunit "CSN Self";

    procedure Start(var This: Codeunit "CSN Self")
    begin
        Me := This;
    end;
}

codeunit 79924 "CSN Self Holder"
{
    var
        S: Codeunit "CSN Self";

    procedure Start()
    begin
        S.Start(S);
    end;
}

page 79925 "CSN Self Page"
{
    var
        H: Codeunit "CSN Self Holder";

    procedure Start()
    begin
        H.Start();
    end;

    procedure Wipe()
    begin
        ClearAll();
    end;
}

codeunit 79926 "CSN Bound Child"
{
    var
        Sub: Codeunit "CSN Store";
        N: Integer;

    procedure Bind()
    begin
        N := 1;
        BindSubscription(Sub);
    end;
}

page 79927 "CSN Bound Page"
{
    var
        C: Codeunit "CSN Bound Child";

    procedure Set(var X: Codeunit "CSN Bound Child")
    begin
        C := X;
    end;

    procedure Wipe()
    begin
        ClearAll();
    end;
}

table 79928 "CSN Holder Row"
{
    fields { field(1; No; Integer) { } }
    keys { key(PK; No) { } }

    var
        B: Codeunit "CSN Byte Store";

    procedure SetB(var X: Codeunit "CSN Byte Store")
    begin
        B := X;
    end;
}

tableextension 79929 "CSN Holder Row Ext" extends "CSN Holder Row"
{
    var
        Arr: array[2] of Codeunit "CSN Plain Value";

    procedure SetArr(var X: Codeunit "CSN Plain Value")
    begin
        Arr[1] := X;
    end;

    procedure WipeExt()
    begin
        ClearAll();
    end;
}

page 79930 "CSN Value Page"
{
    var
        S: Codeunit "CSN Plain Value";

    procedure Set(var X: Codeunit "CSN Plain Value")
    begin
        S := X;
    end;

    procedure Wipe()
    begin
        ClearAll();
    end;
}

pageextension 79931 "CSN Value Page Ext" extends "CSN Value Page"
{
    var
        Arr: array[2] of Codeunit "CSN Plain Value";
}

report 79932 "CSN Running"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "CSN Row") { }
    }

    var
        S: Codeunit "CSN Plain Value";

    trigger OnPreReport()
    begin
        ClearAll();
    end;

    procedure Set(var X: Codeunit "CSN Plain Value")
    begin
        S := X;
    end;
}
