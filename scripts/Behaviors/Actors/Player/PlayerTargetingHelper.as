class PlayerTargetingHelper
{
	Player@ m_player;
	Skills::Skill@ m_targetingSkill;
	Skills::Skill@ m_queuedSkill;
	int m_queuedCounter;
	UnitPtr m_targetEffect;
	
	vec2 m_gamepadRelTarget;
	bool m_gamepadRelTargetMoving;
	int m_charging;
	//float m_targetingDist;
	
	Skills::Skill@ m_autoCastingSkill;
	bool m_autoCastPressed;

	array<string> m_queuedFloatingTexts;
	int m_floatingTextTimer;

	PlayerTargetingHelper(Player@ player)
	{
		@m_player = player;
		@m_autoCastingSkill = null;
		m_autoCastPressed = false;
		m_floatingTextTimer = 0;
	}
	
	void SetSkill(Skills::Skill@ skill)
	{
		if (skill !is null && m_targetingSkill !is null)
			m_targetingSkill.m_isActive = false;

		@m_targetingSkill = skill;
		skill.m_isActive = true;
		
		skill.StartCharge();
		
		//Skills::TargetingParams params;
		//m_targetingSkill.GetTargetingMode(params);
		//m_targetingDist = (params.rangeMax + params.rangeMin) / 2.0f;
		m_gamepadRelTargetMoving = false;
		
		if (m_targetEffect.IsValid())
		{
			m_targetEffect.Destroy();
			m_targetEffect = UnitPtr();
		}
	}
	
	void OnDestroyed()
	{
		if (m_targetEffect.IsValid())
		{
			m_targetEffect.Destroy();
			m_targetEffect = UnitPtr();
		}
	}
	
	vec2 CalcGamepadTargetPos(float targetingDist, vec2 aimDir, Skills::TargetingParams@ params, int dt)
	{
		if (m_player.m_record.actor is null)
			return vec2();
		
		
		vec2 plrPos = xy(m_player.m_record.actor.m_unit.GetPosition());
/*		
		float dist = lerp(params.rangeMin, params.rangeMax, targetingDist * targetingDist);

		if (params.needsRaycast)
		{
			auto ray = g_scene.Raycast(plrPos, plrPos + aimDir * dist, ~0, RaycastType::Aim);
			for (uint i = 0; i < ray.length(); i++)
			{
				UnitPtr unit = ray[i].FetchUnit(g_scene);
				if (cast<PlayerBase>(unit.GetScriptBehavior()) is null)
				{
					dist *= ray[i].fraction;
					break;
				}
			}
			
			//dist = max(params.rangeMin, dist);
		}
		
		auto relDir = aimDir * dist;
		auto ret = relDir;
		if (m_gamepadRelTargetInterpolating)
			ret = lerp(m_gamepadRelTarget, relDir, 0.15f);
		else
			m_gamepadRelTargetInterpolating = true;
		m_gamepadRelTarget = ret;
		return plrPos + ret;
		*/
		
		
		float targetingSpeed = GetVarFloat("g_float_control_targeting_speed");
		if (m_gamepadRelTargetMoving)
		{
			if (GetVarBool("g_float_control_targeting_absolute"))
			{
				vec2 target = aimDir * lerp(params.rangeMin, params.rangeMax, targetingDist);
				vec2 delta = target - m_gamepadRelTarget;
				float deltaLen = length(delta);
				if (deltaLen > 0)
					delta /= deltaLen;
				
				float toMove = dt * targetingSpeed;
				if (deltaLen < toMove)
					m_gamepadRelTarget = target;
				else
					m_gamepadRelTarget += delta * toMove;
			}
			else
				m_gamepadRelTarget += aimDir * targetingDist * dt * targetingSpeed;
		}
		else
		{
			m_gamepadRelTarget = aimDir * clamp(150, params.rangeMin, params.rangeMax);
			m_gamepadRelTargetMoving = true;
		}

		if (params.needsRaycast)
		{
			auto ray = g_scene.Raycast(plrPos, plrPos + m_gamepadRelTarget, ~0, params.raycastAnyExceptActors ? RaycastType::Any : RaycastType::Aim);
			for (uint i = 0; i < ray.length(); i++)
			{
				if (params.raycastAnyExceptActors)
				{
					RaycastResult res = ray[i];
					if (res.fixture.IsSensor())
						continue;

					UnitPtr unit = res.FetchUnit(g_scene);
					if(cast<Actor>(unit.GetScriptBehavior()) !is null)
						continue;

					m_gamepadRelTarget = ray[i].point - plrPos;
					break;
				}

				UnitPtr unit = ray[i].FetchUnit(g_scene);
				if (cast<PlayerBase>(unit.GetScriptBehavior()) is null)
				{
					m_gamepadRelTarget = ray[i].point - plrPos;
					break;
				}
			}
		}

		float len = length(m_gamepadRelTarget);
		if (len < params.rangeMin || len > params.rangeMax)
			m_gamepadRelTarget = normalize(m_gamepadRelTarget) * min(params.rangeMax, max(params.rangeMin, len));

		return plrPos + m_gamepadRelTarget;
	}
	
	vec2 CalcMouseTargetPos(vec2 mousePos, Skills::TargetingParams@ params, int idt = -1)
	{
		if (m_player.m_record.actor is null)
			return mousePos;
		
		vec2 plrPos;
		
		if (idt < 0)
			plrPos = xy(m_player.m_record.actor.m_unit.GetPosition());
		else
			plrPos = xy(m_player.m_record.actor.m_unit.GetInterpolatedPosition(idt));
		
		vec2 dir = mousePos - plrPos;
		float dist = length(dir);
		dir /= dist;
		
		dist = min(params.rangeMax, max(params.rangeMin, dist));
		
		if (params.needsRaycast)
		{
			auto ray = g_scene.Raycast(plrPos, plrPos + dir * dist, ~0, params.raycastAnyExceptActors ? RaycastType::Any : RaycastType::Aim);
			for (uint i = 0; i < ray.length(); i++)
			{
				if (params.raycastAnyExceptActors)
				{
					RaycastResult res = ray[i];
					if (res.fixture.IsSensor())
						continue;

					UnitPtr unit = res.FetchUnit(g_scene);
					if(cast<Actor>(unit.GetScriptBehavior()) !is null)
						continue;

					m_gamepadRelTarget = ray[i].point - plrPos;
					break;
				}

				UnitPtr unit = ray[i].FetchUnit(g_scene);
				if (cast<PlayerBase>(unit.GetScriptBehavior()) is null)
				{
					dist *= ray[i].fraction;
					break;
				}
			}
			
			//dist = max(params.rangeMin, dist);
		}
		
		return plrPos + dir * dist;
	}
	
	void TriggerModifierEffects(Skills::Skill@ skill)
	{
		if (skill.m_type == PlayerSkillType::MainHand || skill.m_type == PlayerSkillType::OffHand)
		{
			m_player.m_record.TriggerModifierEffects(Modifiers::EffectTrigger::Attack, m_player, skill);
			m_player.m_record.TriggerModifierQuantityEffects(Modifiers::QuantityTrigger::AttackCast, 1, 0, null, skill);
		}
		else if (skill.m_type == PlayerSkillType::Dash)
			m_player.m_record.TriggerModifierEffects(Modifiers::EffectTrigger::Dash, m_player, skill);
		else
		{
			m_player.m_record.TriggerModifierEffects(Modifiers::EffectTrigger::CastSpell, m_player, skill);
			m_player.m_record.TriggerModifierQuantityEffects(Modifiers::QuantityTrigger::SpellCast, 1, 0, null, skill);
		}
	}
	
	bool IsPlayerUsingNonInterruptibleSkill()
	{
		for (uint i = 0; i < m_player.m_skills.length(); i++)
		{
			auto skill = m_player.m_skills[i];
			if (skill is m_autoCastingSkill)
				continue;
			if (skill.m_type == PlayerSkillType::MainHand)
				continue;
			if (skill.IsActive())
				return true;
		}
		return false;
	}

	void QueueFloatingText(const string &in text)
	{
		m_queuedFloatingTexts.insertLast(text);
	}

	void UpdateQueuedFloatingTexts(int dt)
	{
		if (m_queuedFloatingTexts.length() == 0)
			return;

		m_floatingTextTimer -= dt;
		if (m_floatingTextTimer <= 0)
		{
			string text = m_queuedFloatingTexts[0];
			m_queuedFloatingTexts.removeAt(0);
			AddFloatingText(FloatingTextType::Pickup, text, m_player.m_unit.GetPosition());
			m_floatingTextTimer = 500;
		}
	}

	void UpdateAutoUseState()
	{
		if (m_player is null || m_player.m_skills.length() == 0)
			return;

		uint now = g_scene.GetTime();
		for (uint i = 0; i < m_player.m_skills.length(); i++)
		{
			auto skill = m_player.m_skills[i];
			if (skill.GetTargetingMode() == Skills::TargetingMode::Passive)
				continue;
			if (skill.m_type != PlayerSkillType::MainHand && skill.m_type != PlayerSkillType::OffHand && skill.m_type != PlayerSkillType::Spell)
				continue;

			auto btn = GetSkillInputRaw(skill);
			if (btn.Pressed)
			{
				uint diff = now - skill.m_lastPressTime;
				if (diff > 0 && diff < 300)
				{
					skill.m_autoUse = !skill.m_autoUse;
					if (skill.m_autoUse)
					{
						QueueFloatingText(skill.GetModifierProviderName() + " : AUTO");
						for (uint j = 0; j < m_player.m_skills.length(); j++)
						{
							auto other = m_player.m_skills[j];
							if (other !is skill && other.m_autoUse)
							{
								other.m_autoUse = false;
								QueueFloatingText(other.GetModifierProviderName() + " : MANUAL");
							}
						}
					}
					else
						QueueFloatingText(skill.GetModifierProviderName() + " : MANUAL");
					
					PlaySound3D(m_player.m_sndCooldown, m_player.m_unit.GetPosition());
				}
				skill.m_lastPressTime = now;
			}
		}

		if (IsPlayerUsingNonInterruptibleSkill())
		{
			if (m_autoCastingSkill !is null && !m_autoCastingSkill.IsActive())
				@m_autoCastingSkill = null;
			return;
		}

		if (m_autoCastingSkill !is null)
		{
			if (m_autoCastingSkill.IsActive())
				m_autoCastPressed = false;
			
			if (!m_autoCastingSkill.IsActive() && !m_autoCastPressed)
				@m_autoCastingSkill = null;
			else if (!m_autoCastingSkill.IsActive() && !m_autoCastingSkill.CanActivate(false))
				@m_autoCastingSkill = null;
		}

		if (m_autoCastingSkill is null)
		{
			for (uint i = 0; i < m_player.m_skills.length(); i++)
			{
				auto skill = m_player.m_skills[i];
				if (skill.m_autoUse && skill.CanActivate(false))
				{
					@m_autoCastingSkill = skill;
					m_autoCastPressed = true;
					break;
				}
			}
		}
	}

	bool Update(int dt, vec2 aimDir)
	{
		UpdateQueuedFloatingTexts(dt);
		UpdateAutoUseState();

		if (m_targetingSkill is null)
		{
			if (m_targetEffect.IsValid())
			{
				m_targetEffect.Destroy();
				m_targetEffect = UnitPtr();
			}
			
			m_charging = 0;
			return false;
		}
		
		auto input = GetInput(Focus::GAMEPLAY);
		Skills::TargetingParams params;
		auto targetMode = m_targetingSkill.GetTargetingMode(params);

		bool cancel = false;
		if (targetMode == Skills::TargetingMode::TargetAOE)
		{
			vec2 targetPos;
			if (input.UsingGamepad)
			{
				float aimLen = 0;
				auto maps = GetControlBindings().GetMaps();
				for (uint i = 0; i < maps.length(); i++)
				{
					if (maps[i].Gamepad || maps[i].Joystick)
					{
						auto bindings = maps[i].GetBindings();
						uint bindLen = bindings.length();
						
						for (uint j = 0; j < bindLen; j++)
						{
							if (bindings[j].Action == "mousemove")
							{
								aimLen = lengthsq(bindings[j].GetVector());
								//aimLen = aimLen * aimLen;
								break;
							}
						}
					}
				}
			
				//m_targetingDist = min(params.rangeMax, max(params.rangeMin, m_targetingDist));
				targetPos = CalcGamepadTargetPos(aimLen, aimDir, params, dt);
			}
			else
				targetPos = CalcMouseTargetPos(xy(ToWorldspace(input.MousePos)), params);
		
			if (!m_targetEffect.IsValid())
			{
				dictionary ePs = {
					{ 'size', params.targetSz }
				};
				m_targetEffect = PlayEffect("effects/player/target_aoe.effect", targetPos, ePs);

				auto behavior = cast<EffectBehavior>(m_targetEffect.GetScriptBehavior());
				behavior.m_looping = true;
			}
			else
				m_targetEffect.SetPosition(xyz(targetPos), true);


			bool activate = input.MainHandAttack.Pressed || m_targetingSkill.m_autoUse;
			cancel = input.OffHandAttack.Pressed || input.Skill1.Pressed;
			
			if (GetVarBool("g_quickcast"))
			{
				auto button = GetSkillInput(m_targetingSkill);
				activate = !button.Down || m_targetingSkill.m_autoUse;
			}
			
			if (activate)
			{
				if (m_targetingSkill.Activate(targetPos, 1.0f))
				{
					CancelOther(m_targetingSkill, aimDir);
					TriggerModifierEffects(m_targetingSkill);
				}
				
				m_targetingSkill.m_isActive = false;
				@m_targetingSkill = null;
				return true;
			}
		}
		else if (targetMode == Skills::TargetingMode::DirectionCharge)
		{
			cancel = GetSkillCanceledInput(m_targetingSkill);
			
			float angle = atan(aimDir.y, aimDir.x);
			auto pos = m_player.m_unit.GetPosition();
			
			float ch = min(1.0f, m_charging / float(params.chargeTime));
			if (!m_targetEffect.IsValid())
			{
				dictionary ePs = {
					{ 'size', 32 },
					{ 'angle', angle },
					{ 'charge', ch }
				};
				m_targetEffect = PlayEffect("effects/player/target_dir.effect", xy(pos), ePs);
				
				auto behavior = cast<EffectBehavior>(m_targetEffect.GetScriptBehavior());
				behavior.m_looping = true;
			}
			
			auto behavior = cast<EffectBehavior>(m_targetEffect.GetScriptBehavior());
			behavior.m_params.Set('angle', angle);
			behavior.m_params.Set('charge', ch);
			m_targetEffect.SetPosition(pos, true);
			
			auto btn = GetSkillInput(m_targetingSkill);
			int cdt = int(m_targetingSkill.GetTotalSkillCastSpeed() * dt);
			
			bool charging = btn.Down && (params.chargeTimeMax <= 0 || m_charging < params.chargeTimeMax);
			if (m_targetingSkill.m_autoUse)
			{
				int maxCharge = params.chargeTimeMax > 0 ? params.chargeTimeMax : params.chargeTime;
				charging = m_charging < maxCharge;
			}
			if (charging && params.channelCost !is null && params.channelCostFreq > 0)
			{
				auto castCost = m_targetingSkill.GetCost();
				int n = ((m_charging + cdt) / params.channelCostFreq) - (m_charging / params.channelCostFreq);
				for (int i = 0; i < n; i++)
				{
					if (!m_player.CanAfford(castCost, params.channelCost) || !m_player.UsePoints(true, false, params.channelCost))
					{
						charging = false;
						break;
					}
				}
				
			}
			
			if (!charging)
			{
				if (m_targetingSkill.Activate(aimDir, ch))
				{
					CancelOther(m_targetingSkill, aimDir);
					TriggerModifierEffects(m_targetingSkill);
				}
				
				m_targetingSkill.m_isActive = false;
				@m_targetingSkill = null;
				return true;
			}
			else
				m_charging += cdt;
		}
		//else if (targetMode == Skills::TargetingMode::Channeling)
		
		else
		{
			cancel = GetSkillCanceledInput(m_targetingSkill);
			
			float angle = atan(aimDir.y, aimDir.x);
			auto pos = m_player.m_unit.GetPosition();
			
			if (!m_targetEffect.IsValid())
			{
				dictionary ePs = {
					{ 'size',  32 },
					{ 'angle',  angle },
					{ 'charge',  0.0f }
				};
				m_targetEffect = PlayEffect("effects/player/target_dir.effect", xy(pos), ePs);
				
				auto behavior = cast<EffectBehavior>(m_targetEffect.GetScriptBehavior());
				behavior.m_looping = true;
			}
			
			auto behavior = cast<EffectBehavior>(m_targetEffect.GetScriptBehavior());
			behavior.m_params.Set('angle', angle);
			behavior.m_params.Set('charge', 0.0f);
			m_targetEffect.SetPosition(pos, true);
			
			bool activate = input.MainHandAttack.Pressed || m_targetingSkill.m_autoUse;
			cancel = input.OffHandAttack.Pressed || input.Skill1.Pressed;
			
			if (GetVarBool("g_quickcast"))
			{
				auto button = GetSkillInput(m_targetingSkill);
				activate = !button.Down || m_targetingSkill.m_autoUse;
			}
			
			if (activate)
			{
				if (m_targetingSkill.Activate(aimDir, 1.0f))
				{
					CancelOther(m_targetingSkill, aimDir);
					TriggerModifierEffects(m_targetingSkill);
				}
				
				m_targetingSkill.m_isActive = false;
				@m_targetingSkill = null;
				return true;
			}
		}
		
		
		if (cancel)
		{
			m_targetingSkill.m_isActive = false;
			@m_targetingSkill = null;
			return false;
		}
		
		return false;
	}
	
	void CancelOther(Skills::Skill@ skill, vec2 aimDir)
	{
		//print("Cancel other: " + skill.m_id);
		for (uint i = 0; i < m_player.m_skills.length(); i++)
		{
			auto cskill = m_player.m_skills[i];
			if (!cskill.IsActive())
				continue;
			
			if (skill is cskill)
				continue;
			
			auto targetMode = cskill.GetTargetingMode();
			if (targetMode == Skills::TargetingMode::Toggle)
				continue;
			
			//print("Deactivating: " + cskill.m_id);
			
			cskill.Deactivate();
			if (targetMode == Skills::TargetingMode::Channeling)
			{
				cskill.Release(aimDir);
				cskill.m_isActive = false;
			}
		}
	}
	
	bool CheckSkillBlocked(Skills::Skill@ skill)
	{
		if (skill.m_equipmentSource !is null)
		{
			if (!m_player.m_record.equipped.MayEquip(skill.m_equipmentSource))
				return true;
		}
		
		bool isAttack = skill.m_type == PlayerSkillType::MainHand || skill.m_type == PlayerSkillType::OffHand;
		bool isSpell = skill.m_type == PlayerSkillType::Spell;
		
		if (isAttack && m_player.m_buffs.Disarm())
			return true;
		
		if (isSpell && m_player.m_buffs.Silence())
			return true;
		
		if (skill.IgnoreBlocking())
			return false;
		
		if (skill.SelfBlocking())
			return true;
		
		for (uint i = 0; i < m_player.m_skills.length(); i++)
		{
			auto cskill = m_player.m_skills[i];
			
			if (!cskill.IsActive())
				continue;
			
			if (skill is cskill)
				continue;
			
			if (cskill.IsBlocking())
				return true;
		}
		
		return false;
	}
	
	bool CheckQueued(Skills::Skill@ skill)
	{
		--m_queuedCounter;
		if (m_queuedSkill !is skill)
		{
			m_queuedCounter = Tweak::SkillInputBufferFrames;
			@m_queuedSkill = skill;
		}
		
		if (m_queuedCounter <= 0)
		{
			@m_queuedSkill = null;
			return skill.CanActivate(true);
		}
		
		if (skill.CanActivate(false))
		{
			@m_queuedSkill = null;
			m_queuedCounter = 0;
			return true;
		}
		
		return false;
	}
	
	void CheckUseSkill(Skills::Skill@ skill, vec2 aimDir)
	{
		Skills::TargetingParams targetParams;
		auto targetMode = skill.GetTargetingMode(targetParams);
		
		if (!skill.IgnoreBlocking() && (m_targetingSkill !is null || CheckSkillBlocked(skill)))
		{
			skill.m_wasBlocked = true;
			if (skill.IsActive())
			{
				skill.Deactivate();
				
				if (targetMode == Skills::TargetingMode::Channeling)
				{
					skill.Release(aimDir);
					skill.m_isActive = false;
				}
			}
			
			return;
		}
		
		bool wasBlocked = skill.m_wasBlocked;
		skill.m_wasBlocked = false;
		
		auto btn = GetSkillInput(skill);
		bool downPrev = !btn.Pressed;
		
		if (targetParams.repeating)
		{
			if (targetMode == Skills::TargetingMode::Channeling)
			{
				if (!skill.IsActive())
					downPrev = false;
			}
			else if (targetMode == Skills::TargetingMode::DirectionCharge)
			{
				if (!skill.IsActive())
					downPrev = false;
			}
		}
		
		if (btn.Down && (!downPrev || m_queuedSkill is skill))
		{
			//print("Trying to activate: " + skill.m_id + ", button is: " + btn.Down + ", " + downPrev);
			
			if (targetMode == Skills::TargetingMode::Toggle)
			{
				if (!skill.m_isActive)
				{
					if (CheckQueued(skill) && skill.Activate(aimDir, 1.0f))
					{
						CancelOther(skill, aimDir);
						TriggerModifierEffects(skill);
					}
				}
				else
				{
					skill.m_isActive = false;
					skill.Deactivate();
				}
			}
			else if (targetMode == Skills::TargetingMode::TargetAOE || targetMode == Skills::TargetingMode::DirectionCharge)
			{
				if (skill.IsActive())
				{
					skill.m_isActive = false;
					skill.Deactivate();
				}
			
				if (CheckQueued(skill) && skill.CanActivate())
					SetSkill(skill);
			}
			else
			{
				if (skill.IsActive())
					return;
			
				if (CheckQueued(skill) && skill.Activate(aimDir, 1.0f))
				{
					CancelOther(skill, aimDir);
					
					auto now = g_scene.GetTime();
					bool triggerEffects = false;
					if (targetMode == Skills::TargetingMode::Channeling)
					{
						int delta = now - skill.m_lastTriggerTime;
						if (delta < 0 || delta > 300)
							triggerEffects = true;
					}
					else
						triggerEffects = true;
					
					if (triggerEffects)
					{
						skill.m_lastTriggerTime = now;
						TriggerModifierEffects(skill);
					}
				}
			}
		}
		else if (btn.Down)
		{
			/*
			if (targetMode == Skills::TargetingMode::Channeling && targetParams.repeating)
			{
				if (!skill.IsActive() && CheckQueued(skill) && skill.Activate(aimDir, 1.0f))
				{
					CancelOther(skill, aimDir);
					TriggerModifierEffects(skill);
				}
			}
			else 
			*/
			if (targetMode == Skills::TargetingMode::DirectionRepeating)
			{
				//print("Holding: " + skill.m_id);
				
				for (uint i = 0; i < m_player.m_skills.length(); i++)
				{
					auto cskill = m_player.m_skills[i];
					if (!cskill.IsActive())
						continue;
					
					if (cskill.GetTargetingMode() == Skills::TargetingMode::DirectionRepeating)
						return;
				}
				
				if (skill.Activate(aimDir, 1.0f))
				{
					CancelOther(skill, aimDir);
					TriggerModifierEffects(skill);
				}
			}
		}

		if (targetMode == Skills::TargetingMode::Channeling)
		{
		/*
			if (btn.down)
			{
				//skill.Hold(dt, aimDir);
				skill.m_isActive = true;
			}
		*/
			if ((!btn.Down && downPrev) || (!btn.Down && skill.m_isActive))
			{
				skill.Release(aimDir);
				skill.m_isActive = false;
			}
		}
		else if (!btn.Down && downPrev)
			skill.Release(aimDir);
	}

	bool TryUseSkill(Skills::Skill@ skill)
	{
		//print("Try use skill " + skill.m_id);
		if (CheckSkillBlocked(skill))
		{
			//print("Skill blocked " + skill.m_id);
			return false;
		}
		
		auto targetMode = skill.GetTargetingMode();
	
		if (targetMode == Skills::TargetingMode::Toggle)
		{
			if (!skill.m_isActive && skill.Activate(vec2(), 1.0f))
			{
				CancelOther(skill, vec2());
				TriggerModifierEffects(skill);
				skill.m_isActive = true;
			}
			else if (skill.m_isActive)
			{
				skill.m_isActive = false;
				skill.Deactivate();
			}
		}
		else
		{
			if (skill.IsActive())
			{
				//print("Still active!");
				return false;
			}

			if (skill.CanActivate())
			{
				CancelOther(skill, vec2());
				SetSkill(skill);
			}
		}
		
		return true;
	}
	
	ButtonState GetSkillInputRaw(Skills::Skill@ skill)
	{
		auto input = GetInput(Focus::GAMEPLAY);
		
		//print("GetSkillInputRaw " + skill.m_id + ", " + int(skill.m_type));
		
		
		if (skill.m_type == PlayerSkillType::MainHand)
			return input.MainHandAttack;
		if (skill.m_type == PlayerSkillType::OffHand)
			return input.OffHandAttack;
		if (skill.m_type == PlayerSkillType::Dash)
			return input.Dash;
		
		int idx = 0;
		uint skillLen = m_player.m_skills.length();
		for (uint i = 1; i < skillLen; i++)
		{
			if (m_player.m_skills[i].GetTargetingMode() == Skills::TargetingMode::Passive)
				continue;
			if (m_player.m_skills[i].m_type != PlayerSkillType::Spell)
				continue;
			
			if (m_player.m_skills[i] is skill)
				break;
			
			idx++;
		}
		
		switch (idx)
		{
		case 0: return input.Skill1;
		case 1: return input.Skill2;
		case 2: return input.Skill3;
		}
		
		return input.Skill3;
	}

	ButtonState GetSkillInput(Skills::Skill@ skill)
	{
		if (m_autoCastingSkill !is null)
		{
			if (skill is m_autoCastingSkill)
			{
				ButtonState btn;
				btn.Down = true;
				btn.Pressed = m_autoCastPressed;
				btn.Released = false;
				btn.Delta = 0;
				return btn;
			}
			else
			{
				ButtonState btn;
				btn.Down = false;
				btn.Pressed = false;
				btn.Released = false;
				btn.Delta = 0;
				return btn;
			}
		}
		return GetSkillInputRaw(skill);
	}

	bool GetSkillCanceledInput(Skills::Skill@ skill)
	{
		int idx = -1;
		uint skillLen = m_player.m_skills.length();
		for (uint i = 1; i < skillLen; i++)
		{
			if (m_player.m_skills[i].GetTargetingMode() == Skills::TargetingMode::Passive)
				continue;

			idx++;
			if (skill is m_player.m_skills[i])
				continue;
				
			auto input = GetSkillInput(m_player.m_skills[i]);
			if (input.Down)
				return true;
		}

		return false;
	}
}
