// A set of views. Its own codeunit: a refusal of main in an earlier test does not flag these.
codeunit 79862 "NB G1 View Tests"
{
    Subtype = Test;

    [Test]
    procedure View_DeleteAll()
    var
        A: Record "NB G1 View Delete";
        B: Record "NB G1 View Delete";
        I: Integer;
        Left: Text;
    begin
        for I := 1 to 4 do begin
            A.Id := I;
            A.Insert();
        end;
        A.FilterGroup(1);
        A.SetView('where(Id=filter(2..3))');
        A.FilterGroup(0);
        B.DeleteAll();
        for I := 1 to 4 do
            if B.Get(I) then
                Left += Format(I);
        Check(Left, '14');
    end;

    [Test]
    procedure View_ModifyAll_DatabaseTrigger()
    var
        A: Record "NB G1 View Modify";
        B: Record "NB G1 View Modify";
        I: Integer;
        Tags: Text;
    begin
        for I := 1 to 4 do begin
            A.Id := I;
            A.Insert();
        end;
        A.FilterGroup(1);
        A.SetView('where(Id=filter(2..3))');
        A.FilterGroup(0);
        B.ModifyAll(Tag, 1);
        for I := 1 to 4 do begin
            B.Get(I);
            Tags += Format(B.Tag);
        end;
        Check(Tags, '0110');
    end;

    [Test]
    procedure View_EmptyTable_DeleteAll()
    var
        A: Record "NB G1 View Empty";
        B: Record "NB G1 View Empty";
    begin
        A.FilterGroup(1);
        A.SetView('where(Id=filter(2..3))');
        A.FilterGroup(0);
        B.DeleteAll();
        B.ModifyAll(Tag, 1);
    end;

    [Test]
    procedure View_OtherSetRange_Merges()
    var
        A: Record "NB G1 View Range";
        B: Record "NB G1 View Range";
        T: Record "NB G1 View Range";
        I: Integer;
    begin
        for I := 1 to 4 do begin
            A.Id := I;
            A.Tag := I mod 2;
            A.Insert();
        end;
        A.FilterGroup(1);
        A.SetView('where(Id=filter(2..4))');
        A.FilterGroup(0);
        B.FilterGroup(1);
        B.SetRange(Tag, 1);
        B.FilterGroup(0);
        Check(Format(T.Count()) + Format(B.Count()), '11');
    end;

    [Test]
    procedure View_OtherSetFilter_Merges()
    var
        A: Record "NB G1 View Filter";
        B: Record "NB G1 View Filter";
        T: Record "NB G1 View Filter";
        I: Integer;
    begin
        for I := 1 to 4 do begin
            A.Id := I;
            A.Tag := I mod 2;
            A.Insert();
        end;
        A.FilterGroup(1);
        A.SetView('where(Id=filter(2..4))');
        A.FilterGroup(0);
        B.FilterGroup(1);
        B.SetFilter(Tag, '%1', 1);
        B.FilterGroup(0);
        Check(Format(T.Count()) + Format(B.Count()), '11');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected %1, got %2.', Expected, Actual);
    end;
}
