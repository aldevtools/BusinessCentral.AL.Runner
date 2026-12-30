// The part of a record that does not run ClearAll, holding an instance nothing else holds: main put a fresh instance
// there and ran on. Plus the bound shapes: an unshared holder of a bound child, and a bound SingleInstance codeunit.
codeunit 79933 "CSN Temp Byte Store"
{
    var
        TempRow: Record "CSN Row" temporary;
        Raw: Byte;

    procedure Fill()
    begin
        TempRow.No := TempRow.Count() + 1;
        TempRow.Insert();
    end;

    procedure Rows(): Integer
    begin
        exit(TempRow.Count());
    end;
}

codeunit 79934 "CSN Bound Byte Store"
{
    EventSubscriberInstance = Manual;

    var
        N: Integer;
        Raw: Byte;

    procedure Bind()
    begin
        N := 1;
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CSN Publisher", 'OnPing', '', false, false)]
    local procedure OnPing()
    begin
        N += 1;
    end;
}

table 79935 "CSN Temp Part Row"
{
    fields { field(1; No; Integer) { } }
    keys { key(PK; No) { } }

    var
        S: Codeunit "CSN Temp Byte Store";

    procedure Fill()
    begin
        S.Fill();
    end;

    procedure Rows(): Integer
    begin
        exit(S.Rows());
    end;
}

tableextension 79936 "CSN Temp Part Row Ext" extends "CSN Temp Part Row"
{
    procedure WipeExt()
    begin
        ClearAll();
    end;
}

table 79937 "CSN Bound Part Row"
{
    fields { field(1; No; Integer) { } }
    keys { key(PK; No) { } }

    var
        S: Codeunit "CSN Bound Byte Store";

    procedure Bind()
    begin
        S.Bind();
        BindSubscription(S);
    end;

    procedure Get(): Integer
    begin
        exit(S.Get());
    end;
}

tableextension 79938 "CSN Bound Part Row Ext" extends "CSN Bound Part Row"
{
    procedure WipeExt()
    begin
        ClearAll();
    end;
}

codeunit 79939 "CSN Temp Part Tests"
{
    Subtype = Test;

    [Test]
    procedure TableOtherPart_TempRowsUnmeasuredKind()
    var
        Row: Record "CSN Temp Part Row";
    begin
        Row.Fill();
        Row.WipeExt();
        Error('OBS[%1]', Row.Rows());
    end;
}

codeunit 79940 "CSN Bound Part Tests"
{
    Subtype = Test;

    [Test]
    procedure TableOtherPart_BoundUnmeasuredKind()
    var
        Row: Record "CSN Bound Part Row";
    begin
        Row.Bind();
        Row.WipeExt();
        Error('OBS[%1]', Row.Get());
    end;
}

codeunit 79941 "CSN Bound Holder"
{
    var
        C: Codeunit "CSN Bound Child";

    procedure Bind()
    begin
        C.Bind();
    end;
}

codeunit 79942 "CSN Bound Holder Owner"
{
    var
        H: Codeunit "CSN Bound Holder";

    procedure Run(): Text
    var
        Publisher: Codeunit "CSN Publisher";
    begin
        H.Bind();
        ClearAll();
        Publisher.OnPing();
        exit('ran');
    end;
}

codeunit 79943 "CSN Bound Single"
{
    SingleInstance = true;
    EventSubscriberInstance = Manual;

    var
        N: Integer;

    procedure Bump()
    begin
        N += 1;
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CSN Publisher", 'OnPing', '', false, false)]
    local procedure OnPing()
    begin
        N += 1;
    end;
}

codeunit 79944 "CSN Bound Single Owner"
{
    var
        S: Codeunit "CSN Bound Single";

    procedure Run(): Text
    begin
        S.Bump();
        BindSubscription(S);
        ClearAll();
        exit(Format(S.Get()));
    end;
}

codeunit 79945 "CSN Bound Holder Tests"
{
    Subtype = Test;

    [Test]
    procedure Holder_BoundChild_Unshared()
    var
        Owner: Codeunit "CSN Bound Holder Owner";
    begin
        Error('OBS[%1]', Owner.Run());
    end;
}

codeunit 79946 "CSN Bound Single Tests"
{
    Subtype = Test;

    [Test]
    procedure BoundSingleInstance()
    var
        Owner: Codeunit "CSN Bound Single Owner";
    begin
        Error('OBS[%1]', Owner.Run());
    end;
}
