my ($questclient, $pet_id);

sub EVENT_SPAWN {
	quest::set_proximity($x-50,$x+50,$y-50,$y+50);
}

sub matching_gator {
	my ($owner, $wanted) = @_;
	return unless $owner;
	for my $i (0 .. $owner->GetPetCount() - 1) {
		my $pet = $owner->GetPetByIndex($i);
		next unless $pet && (!$wanted || $pet->GetID() == $wanted);
		return $pet if $pet->GetCleanName() =~ /^a swamp all?igator$/i;
	}
	return;
}

sub EVENT_ENTER {
	return if $pet_id;
	return unless $client->GetItemIDAt(quest::getinventoryslotid("charm")) % 1000000 == 62815;
	my $pet = matching_gator($client) or return;
	($questclient, $pet_id) = ($name, $pet->GetID());
	$client->Message(15, "Not safe!");
	quest::settimer(1,5);
}

sub EVENT_TIMER {
	return unless $timer =~ /^[123]$/;
	quest::stoptimer($timer);
	return unless $pet_id;
	my $owner = $entity_list->GetClientByName($questclient);
	my $pet = matching_gator($owner, $pet_id);
	unless ($pet) {
		($questclient, $pet_id) = (undef, undef);
		return;
	}
	my @lines = (
		"Must go now!",
		"You sense your alligator ally panic. He thrashes about in conflict, his desire to aid you conflicting with a tremendous fear. Seconds later the creature dies from the shock.",
		"Muck and slime are flung from the beasts tentacles as it swings them wildly in anger at being disturbed",
	);
	$owner->Message(15, $lines[$timer - 1]);
	if ($timer < 3) {
		quest::settimer($timer + 1, 5);
		return;
	}
	$pet->Depop(1);
	quest::spawn2(47208,0,0,-93,-442,-82,0);
	quest::depop_withtimer();
}
