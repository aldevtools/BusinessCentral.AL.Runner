// The other shapes of a kept login binding (deps/partner/src/Shapes.al). No test reads the holder.
codeunit 60974 "LMB Tests D"
{
    Subtype = Test;

    [Test]
    procedure TwoInstancesInBindingOrder()
    begin
        Expect('twins', 'first1;second1;first2;second2;');
    end;

    [Test]
    procedure HeldOneLevelDeeper()
    begin
        Expect('deep', 'deep1;deep2;');
    end;

    [Test]
    procedure BoundSingleInstance()
    begin
        Expect('single', 'single1;single2;');
    end;

    [Test]
    procedure SubscriberOfAnotherApp()
    var
        Publisher: Codeunit "LMB Other Publisher";
        Hits: Text;
    begin
        Hits := Publisher.Raise();
        Hits += Publisher.Raise();
        if Hits <> 'other1;other2;' then
            Error('hits %1', Hits);
    end;

    local procedure Expect(Shape: Text; Expected: Text)
    var
        Publisher: Codeunit "LMB Shape Publisher";
        Hits: Text;
    begin
        Hits := Publisher.Raise(Shape);
        Hits += Publisher.Raise(Shape);
        if Hits <> Expected then
            Error('hits %1', Hits);
    end;
}
