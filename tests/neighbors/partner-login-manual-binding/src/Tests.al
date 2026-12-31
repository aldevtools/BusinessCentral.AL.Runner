// Neighbors of the manual bindings a partner dependency's login subscriber leaves (deps/partner/src/Partner.al).
codeunit 60970 "LMB Inst"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 60971 "LMB Tests A"
{
    Subtype = Test;

    [Test]
    procedure BoundInTheFirstTest()
    begin
        ExpectAll();
    end;

    [Test]
    procedure BoundInTheSecondTest()
    begin
        ExpectAll();
    end;

    [Test]
    procedure ReadsNothing()
    begin
    end;

    [Test]
    procedure HolderSaysBound()
    var
        Holder: Codeunit "LMB Holder";
    begin
        if not Holder.IsBound() then
            Error('not bound');
    end;

    local procedure ExpectAll()
    var
        Publisher: Codeunit "LMB Publisher";
        Hits: Text;
    begin
        Hits := Publisher.Raise();
        if Hits <> 'held;' then
            Error('hits %1', Hits);
    end;
}

codeunit 60972 "LMB Tests B"
{
    Subtype = Test;

    [Test]
    procedure BoundInTheNextTestCodeunit()
    var
        Publisher: Codeunit "LMB Publisher";
        Hits: Text;
    begin
        Hits := Publisher.Raise();
        if Hits <> 'held;' then
            Error('hits %1', Hits);
    end;

    [Test]
    procedure UnbindEndsIt()
    var
        Publisher: Codeunit "LMB Publisher";
        Holder: Codeunit "LMB Holder";
        Hits: Text;
    begin
        Holder.Unbind();
        Hits := Publisher.Raise();
        if Hits <> '' then
            Error('hits %1', Hits);
    end;
}

// A holder the first run does not serve: the second run takes Business Central's order for it.
codeunit 60973 "LMB Tests C"
{
    Subtype = Test;

    [Test]
    procedure HolderOfAnotherShape()
    var
        Holder: Codeunit "LMB Wide Holder";
        Publisher: Codeunit "LMB Wide Publisher";
        Got: Text;
    begin
        Got := Holder.State() + ';' + Publisher.Raise();
        if Got <> 'true;7;wide;' then
            Error('got %1', Got);
    end;
}
