namespace Skills
{
	interface IUncancellableSkill
	{
		bool IsUncancellableActive();
	}

	enum TargetingMode
	{
		Passive,
		Direction,
		DirectionCharge,
		DirectionRepeating,
		TargetAOE,
		Channeling,
		Toggle
	}

	class TargetingParams
	{
		float rangeMin;
		float rangeMax;
		int targetSz;
		bool needsRaycast;
		bool raycastAnyExceptActors;
		int chargeTime;
		int chargeTimeMax;
		PointCost@ channelCost;
		int channelCostFreq;
		bool repeating;
	}

	abstract class Skill : IPreRenderable, IModifierProvider
	{
		Actor@ m_owner;
		ScriptSprite@ m_icon;

		PlayerSkillType m_type;
		string m_id;
		string m_name;
		uint m_skillId;
		string m_actionId;
		uint m_actionIdHash;
		uint64 m_tags;

		bool m_wasBlocked;
		bool m_isActive;
		float m_skillSpeed;
		
		float m_modSkillSpeedMul;
		float m_modCooldownMul;
		float m_modDamageMul;
		
		PointCost m_modCost;
		float m_modCritDamage;
		float m_modCritChance;
		vec2 m_modDamageLeech;
		float m_modSlowScale;
		float m_modSkillSpeedWalk;
		
		bool m_hiddenFromPlrMenu;
		Equipment::Equipment@ m_equipmentSource;

		uint m_lastTriggerTime;

		bool m_autoUse = false;
		uint m_lastPressTime = 0;


		string GetModifierProviderName() { return Resources::GetString(m_name); }

		Skill(UnitPtr unit)
		{
			@m_owner = cast<Actor>(unit.GetScriptBehavior());
		}
		
		void Initialize(Actor@ owner, UnitPtr unit, array<SValue@>@ params, uint id) 
		{
			@m_owner = owner;
			m_skillId = id;
		}
		
		void SetSkillSpeed(float speed) { m_skillSpeed = speed; }
		float GetTotalSkillCastSpeed() { return m_skillSpeed; }
		
		TargetingMode GetTargetingMode(TargetingParams@ params = null) { return TargetingMode::Passive; }
		bool CanActivate(bool warn = true) { return false; }
		bool Activate(vec2 target, float intensity) { return false; }
		void NetActivate(vec2 target, float intensity) {}
		void NetDoActivate(SValue@ param, vec2 target) {}
		void Deactivate() {}
		void NetDeactivate() {}
		void Hold(int dt, vec2 target) {}
		void NetHold(int dt, vec2 target) {}
		void Release(vec2 target) {}
		void NetRelease(vec2 target) {}
		void StartCharge() {}
		
		void Load(SValue@ data) {}
		void Save(SValueBuilder& builder) {}
		void TriggerCooldown() {}
		void ResetCooldown() {}
		void ReduceCooldown(int val) {}
		float GetCooldownProgess(int idt) { return 0; }
		PointCost@ GetCost() { return m_modCost; }
		
		float GetMoveSpeedMul() { return 1.0f; }
		bool IsActive() { return m_isActive; }
		bool IsBlocking() { return false; }
		bool IgnoreBlocking() { return false; }
		bool SelfBlocking() { return false; }
		vec2 GetMoveDir(vec2 currMoveDir) { return vec2(); }
		void OnCollide(UnitPtr unit, vec2 pos, vec2 normal, Fixture@ fxOther) {}
		array<Modifiers::IModifier@>@ GetModifiers() { return null; }
		void RefreshScene(CustomUnitScene@ scene) {}
		void OnDestroy() {}
		
		void Update(int dt, bool walking, vec2 aimDir)
		{
		}

		float GetModSkillSpeedWalk()
		{
			if (m_modSkillSpeedWalk == 1.0f)
				return m_modSkillSpeedWalk;

			if (m_owner !is null && m_owner.m_unit.IsValid() && !m_owner.m_unit.IsDestroyed())
			{
				auto body = m_owner.m_unit.GetPhysicsBody();
				if (body !is null)
				{
					vec2 vel = body.GetLinearVelocity();
					if (lengthsq(vel) > 0.1f)
						return m_modSkillSpeedWalk;
				}
			}

			return 1.0f;
		}

		float GetModSkillSpeedWalk(bool walking)
		{
			return (walking ? m_modSkillSpeedWalk : 1.0f);
		}

		string GetFullName(int level)
		{
			string skillName = Resources::GetString(m_name);
			dictionary params = { { "name", skillName }, { "level", level } };
			return Resources::GetString(".skills.fullname", params);
		}

		string GetFullDescription(int level)
		{
			if (m_name.length() == 0 || m_name.substr(0, 1) != ".")
				return m_name + " " + level;
			return Resources::GetString(m_name + "." + level);
		}

		bool PreRender(int idt) { return false; }
	}
	
	class NullSkill : Skill
	{
		NullSkill(UnitPtr unit)
		{
			super(unit);
		}
	}
}
