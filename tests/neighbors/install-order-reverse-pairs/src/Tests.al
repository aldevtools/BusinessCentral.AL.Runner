codeunit 73490 "IORP Tests"
{
    Subtype = Test;

    // Three partner apps note their installs in "IORP Log" (ADR-082): Z depends on X; Y depends on neither (all depend on
    // Base). The declared order is X, Y, Z (dependency apps by app name). The stability variant order.installs=reverse
    // gives Y, X, Z: the pair X/Y flips, the pair Y/Z keeps its order (flipping both would need Z before X). The neighbor
    // tool runs no stability variant: the reversed order is the Rust test install_ranks_tests.rs
    // reverse_flips_each_independent_pair_dependency_order_allows; this app records the declared sequence.

    [Test]
    procedure DeclaredOrderIsXThenYThenZ()
    var
        Log: Record "IORP Log";
        Seq: Text;
    begin
        if Log.FindSet() then
            repeat
                Seq += Log.Who;
            until Log.Next() = 0;
        if Seq <> 'XYZ' then
            Error('install sequence: %1', Seq);
    end;
}
