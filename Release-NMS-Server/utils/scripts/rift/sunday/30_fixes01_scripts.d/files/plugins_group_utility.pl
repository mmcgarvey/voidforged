#::: Author: Trevius
#::: Description: Returns Group members or Raid members if present
#::: Usage: takes a client variable ex: @members = plugin::GetGroupMembers($client)

sub GetGroupMembers{
	my $cl = shift;
	my @group_array;
	my $group = $cl->GetGroup();
	if($group)
	{
		for(my $count = 0; $count < 6; $count++)
		{
			my $cur = $group->GetMember($count);
			if($cur)
			{
				if($cur->IsClient())
				{
					$cur = $cur->CastToClient();
					push(@group_array, $cur);
				}
			}
		}
		return @group_array;
	}
	
	$group = $cl->GetRaid();
	if($group){
		my $gid = $group->GetGroup($cl->GetName());
		print "group is $gid";
		if($gid < 0 || $gid >= 12)
		{
			push(@group_array, $cl);
			return @group_array;
		}
		
		for(my $count = 0; $count < 72; $count++)
		{
			my $cur = $group->GetMember($count);
			if($cur)
			{
				my $c_gid = $group->GetGroup($cur->GetName());
				if($c_gid == $gid)
				{
					push(@group_array, $cur);
				}
			}
		}
		return @group_array;
	}
	
	push(@group_array, $cl);
	return @group_array;
}

#::: Author: Akkadius
#::: Description: Used in conjuction with Instance plugin

sub GetGroupID{ 
	my $client = plugin::val('$client');
	my $ClientGroup = $client->GetGroup();
	if ($ClientGroup){ my $GroupID = $ClientGroup->GetID(); return $GroupID; }
	else{ $GroupID = undef; }
}

#::: Author: ?
#::: Description: Used in conjuction with Instance plugin

sub CastGroupSpell{
	my $cl = shift;
	my $caster = shift;
	my $spell_id = shift;
	
	my $group = $cl->GetGroup();
	if($group){
		$group->CastGroupSpell($caster, $spell_id);
		return;
	}
	
	$group = $cl->GetRaid();
	if($group){
		$group->CastGroupSpell($caster, $spell_id);
		return;
	}	
}

#::: Author: ?
#::: Description: Moves group to destination
#::: Usage: plugin::MoveGroup(zoneid, x, y, z, h)

sub MoveGroup{
	my $cl = shift;
	my $zone_id = shift;
	my $x_dest = shift;
	my $y_dest = shift;
	my $z_dest = shift;
	my $heading_dest = shift;
	my @group_array = plugin::GetGroupMembers($cl);
	
	foreach $ent (@group_array)
	{
		if($ent)
		{
			$ent->MovePC($zone_id, $x_dest, $y_dest, $z_dest, $heading_dest);
		}
	}
}

#::: Author: ?
#::: Description: Moves group to destination instance
#::: Usage: plugin::MoveGroupInstance(zoneid, instanceid, x, y, z, h)

sub MoveGroupInstance{
	my $cl = shift;
	my $zone_id = shift;
	my $instance_id = shift;
	my $x_dest = shift;
	my $y_dest = shift;
	my $z_dest = shift;
	my $heading_dest = shift;
	my @group_array = plugin::GetGroupMembers($cl);
	
	foreach $ent (@group_array)
	{
		if($ent)
		{
			$ent->MovePC($zone_id, $instance_id, $x_dest, $y_dest, $z_dest, $heading_dest);
		}
	}
}

# Usage: plugin::CastOnGroup(SpellID, MaxDist=0, Client=$client);
# This script will cast the spell on the client's group from an NPC (such as a buff bot).
# SpellID - This is just the spell ID to be cast.
# MaxDist - This is an optional field for setting the Max Distance for the spell to land on group members.
# The Default 0 setting for MaxDist disables the check for distance so it will be cast on all group members in zone.
# Client - This is an optional field to set a specific client to cast buffs on their group (Default is the client interacting with the NPC)

sub CastOnGroup {
	my ($spell, $max_dist, $caster) = @_;
	my $npc = plugin::val('$npc');
	$caster ||= plugin::val('$client');
	return unless $npc && $caster;

	my $group = $caster->GetGroup();
	my @targets = $group ? (map { $group->GetMember($_) } 0 .. 5) : ($caster);
	for my $member (@targets) {
		next unless $member;
		# CalculateDistance already returns world units.
		next if $max_dist && $npc->CalculateDistance($member->GetX(), $member->GetY(), $member->GetZ()) > $max_dist;
		$npc->SpellFinished($spell, $member, 0);
		for my $i (0 .. $member->GetPetCount() - 1) {
			my $pet = $member->GetPetByIndex($i);
			$npc->SpellFinished($spell, $pet, 0) if $pet;
		}
	}
}

#::: Author: Akkadius
#::: Description: Messages group
#::: Usage: plugin::MessageGroup(color, message)

sub MessageGroup{
	my $Color = $_[0];
	my $Message = $_[1];
	my $client = plugin::val('$client');
	my @group_array = plugin::GetGroupMembers($client);
	
	foreach $ent (@group_array) {
		if($ent) {
			$ent->Message($Color, $Message);
		}
	}
}

1;