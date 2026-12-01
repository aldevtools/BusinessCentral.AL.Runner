#if BC29PLUS
interface "IMD Base"
{
    procedure Req(): Integer;

    procedure Opt(): Integer
    begin
        exit(5);
    end;
}

interface "IMD Derived" extends "IMD Base"
{
}

codeunit 50100 "IMD Omits" implements "IMD Derived"
{
    procedure Req(): Integer
    begin
        exit(1);
    end;
}
#endif

codeunit 50101 "IMD Neighbor Tests"
{
    Subtype = Test;

    [Test]
    procedure Always()
    begin
    end;

#if BC29PLUS
    [Test]
    procedure SingleExtends_OmittedDefaultThroughBaseVariable()
    var
        Impl: Codeunit "IMD Omits";
        B: Interface "IMD Base";
    begin
        // The measured shape (IxMultiExtendsDefaults.al, corpus pull request 1786): through the base variable it works.
        B := Impl;
        if B.Opt() <> 5 then
            Error('default');
    end;

    [Test]
    procedure SingleExtends_OmittedDefaultThroughDerivedVariable()
    var
        Impl: Codeunit "IMD Omits";
        D: Interface "IMD Derived";
    begin
        // One base: main runs it and the head keeps main's answer (the refusal is for a list of bases only, no interim
        // refusal of a shape main runs). BC 29 raises an error here (header of the same file).
        D := Impl;
        if D.Opt() <> 5 then
            Error('default');
    end;
#endif
}
