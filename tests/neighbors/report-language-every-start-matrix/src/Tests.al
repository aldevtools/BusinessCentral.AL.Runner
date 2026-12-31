table 50101 "M Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
}

// The cells of a BC 28.5 SaveAs run: one test per rule line and source of the dataset's language.
// M_<OnInit>_<OnPre>_<variable>_<session>: 0 none, 1 1031, 2 2057, 3 3079; session E = en-US.
// N_<outer OnInit>_<outer OnPre>_<inner OnInit>.
codeunit 50150 "M Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        A: Codeunit "M Run";
        Log: Codeunit "M Log";

    [Test]
    procedure M_0_0_0_E()
    begin
        A.Go(0, 0, 0, 1033, false, 'M', 'X');
        Has('XML', 'language="en-US"|"PlainCaption">PlainCap<|"LblA">Alpha<|"LblExt">ExtLbl<|"Oid">Report RepCap<');
    end;

    [Test]
    procedure M_1_0_0_E()
    begin
        A.Go(1031, 0, 0, 1033, false, 'M', 'X');
        German('XML');
        Has('XML', '"NoUnitCaption">NoUnitCap<|"OnlyATCaption">OnlyATCap<|"Lg">1031<|"GLg">1033<');
    end;

    [Test]
    procedure M_2_0_0_E()
    begin
        A.Go(2057, 0, 0, 1033, false, 'M', 'X');
        Has('XML', 'language="en-GB"|"PlainCaption">PlainCap<|"LblA">Alpha<|"ModiCaption">ModNew<|"Lg">2057<');
    end;

    [Test]
    procedure M_3_0_0_E()
    begin
        A.Go(3079, 0, 0, 1033, false, 'M', 'X');
        Austrian('XML');
    end;

    [Test]
    procedure M_0_1_0_E()
    begin
        A.Go(0, 1031, 0, 1033, false, 'M', 'X');
        German('XML');
    end;

    [Test]
    procedure M_0_3_0_E()
    begin
        A.Go(0, 3079, 0, 1033, false, 'M', 'X');
        Austrian('XML');
    end;

    [Test]
    procedure M_0_0_1_E()
    begin
        A.Go(0, 0, 1031, 1033, false, 'M', 'X');
        German('XML');
    end;

    [Test]
    procedure M_0_0_3_E()
    begin
        A.Go(0, 0, 3079, 1033, false, 'M', 'X');
        Austrian('XML');
    end;

    [Test]
    procedure M_3_0_1_E()
    begin
        A.Go(3079, 0, 1031, 1033, false, 'M', 'X');
        German('XML');
    end;

    [Test]
    procedure M_0_1_3_E()
    begin
        A.Go(0, 1031, 3079, 1033, false, 'M', 'X');
        Austrian('XML');
    end;

    [Test]
    procedure M_0_0_0_1()
    begin
        A.Go(0, 0, 0, 1031, false, 'M', 'X');
        German('XML');
    end;

    [Test]
    procedure M_0_0_0_2()
    begin
        A.Go(0, 0, 0, 2057, false, 'M', 'X');
        Has('XML', 'language="en-GB"|"PlainCaption">PlainCap<|"LblA">Alpha<');
    end;

    [Test]
    procedure M_0_0_0_3()
    begin
        A.Go(0, 0, 0, 3079, false, 'M', 'X');
        Austrian('XML');
    end;

    [Test]
    procedure V_1_E()
    begin
        A.Go(1031, 0, 0, 1033, true, 'M', 'X');
        Has('XML', 'formatRegion="de-CH"|"PlainCaption">PlainCap-DE<');
    end;

    [Test]
    procedure F_1_E()
    begin
        A.Go(1031, 0, 0, 1033, false, 'F', 'X');
        Has('XML', 'language="de-DE"|formatRegion="de-CH"|"LblA">Alpha-DE<');
    end;

    [Test]
    procedure F_3_E()
    begin
        A.Go(3079, 0, 0, 1033, false, 'F', 'X');
        Has('XML', 'language="de-AT"|formatRegion="de-CH"|"LblA">Alpha-AT<');
    end;

    [Test]
    procedure N_0_0_1()
    begin
        A.Nest(0, 0, 1031, 1033);
        German('INNER');
        Has('OUTER', 'language="en-US"|"PlainCaption">PlainCap<|"LblA">Alpha<');
    end;

    [Test]
    procedure N_2_0_1()
    begin
        A.Nest(2057, 0, 1031, 1033);
        German('INNER');
        Has('OUTER', 'language="en-GB"|"LblA">Alpha<');
        Has('after', 'Lg=2057 GLg=1033');
    end;

    [Test]
    procedure N_1_0_2()
    begin
        A.Nest(1031, 0, 2057, 1033);
        Has('INNER', 'language="en-GB"|"LblA">Alpha<|"LblSib">Sib<');
        Labels('INNER', 16);
        Has('OUTER', 'language="de-DE"|"LblA">Alpha-DE<');
        Has('after', 'Lg=1031 GLg=1033');
    end;

    [Test]
    procedure N_1_0_0()
    begin
        A.Nest(1031, 0, 0, 1033);
        German('INNER');
        Labels('INNER', 16);
    end;

    local procedure German(Part: Text)
    begin
        Has(Part, 'language="de-DE"|"PlainCaption">PlainCap-DE<|"NoCapCaption">NoCap-DE<|"MlCaption">MlDe<|"MlNoCaption">MlNoEn<');
        Has(Part, '"ModiCaption">ModNew-DE<|"OnlyDECaption">OnlyDECap-DE<|"InExtCaption">InExtCap-DE<|"RxCaption">RxCap-DE<');
        Has(Part, '"LblA">Alpha-DE<|"LblExt">ExtLbl-DE<|"Oid">Report RepCap-DE<|"Fc">PlainCap-DE<');
    end;

    // de-AT takes the de-DE unit where de-AT has none.
    local procedure Austrian(Part: Text)
    begin
        Has(Part, 'language="de-AT"|"PlainCaption">PlainCap-AT<|"NoCapCaption">NoCap-AT<|"MlCaption">MlDe<|"MlNoCaption">MlNoEn<');
        Has(Part, '"ModiCaption">ModNew-AT<|"OnlyDECaption">OnlyDECap-DE<|"OnlyATCaption">OnlyATCap-AT<|"LblSib">Sib-DE<');
        Has(Part, '"LblA">Alpha-AT<|"LblExt">ExtLbl-AT<|"Oid">Report RepCap-AT<|"Fc">PlainCap-AT<');
    end;

    local procedure Segment(Name: Text): Text
    var
        Rest: Text;
        P: Integer;
    begin
        Rest := '#' + Log.Get();
        P := StrPos(Rest, '#' + Name);
        if P = 0 then
            Error('no %1 in %2', Name, CopyStr(Rest, 1, 300));
        Rest := CopyStr(Rest, P + 1);
        P := StrPos(Rest, '#');
        if P = 0 then
            exit(Rest);
        exit(CopyStr(Rest, 1, P - 1));
    end;

    local procedure Has(Name: Text; Wanted: Text)
    var
        Got: Text;
        One: Text;
        P: Integer;
    begin
        Got := Segment(Name);
        while Wanted <> '' do begin
            P := StrPos(Wanted, '|');
            if P = 0 then begin
                One := Wanted;
                Wanted := '';
            end else begin
                One := CopyStr(Wanted, 1, P - 1);
                Wanted := CopyStr(Wanted, P + 1);
            end;
            if StrPos(Got, One) = 0 then
                Error('%1: %2 is missing', Name, One);
        end;
    end;

    local procedure Labels(Name: Text; Wanted: Integer)
    var
        Got: Text;
        N: Integer;
        P: Integer;
    begin
        Got := Segment(Name);
        P := StrPos(Got, '<Label ');
        while P > 0 do begin
            N += 1;
            Got := CopyStr(Got, P + 7);
            P := StrPos(Got, '<Label ');
        end;
        if N <> Wanted then
            Error('%1: %2 labels, expected %3', Name, N, Wanted);
    end;
}
