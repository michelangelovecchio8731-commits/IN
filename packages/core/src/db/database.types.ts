export type Json = string | number | boolean | null | { [key: string]: Json | undefined } | Json[];

export type Database = {
  public: {
    Tables: {
      agreement_blackouts: {
        Row: {
          agreement_id: string;
          created_at: string;
          during: unknown;
          id: string;
          note: string | null;
        };
        ComputedFields: never;
        Insert: {
          agreement_id: string;
          created_at?: string;
          during: unknown;
          id?: string;
          note?: string | null;
        };
        Update: {
          agreement_id?: string;
          created_at?: string;
          during?: unknown;
          id?: string;
          note?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'agreement_blackouts_agreement_id_fkey';
            columns: ['agreement_id'];
            isOneToOne: false;
            referencedRelation: 'partner_agreements';
            referencedColumns: ['id'];
          },
        ];
      };
      algorithm_configs: {
        Row: {
          active: boolean;
          created_at: string;
          created_by: string | null;
          id: string;
          kind: Database['public']['Enums']['algorithm_kind'];
          note: string | null;
          version: number;
          weights: NonNullable<Json>;
        };
        ComputedFields: never;
        Insert: {
          active?: boolean;
          created_at?: string;
          created_by?: string | null;
          id?: string;
          kind: Database['public']['Enums']['algorithm_kind'];
          note?: string | null;
          version: number;
          weights: NonNullable<Json>;
        };
        Update: {
          active?: boolean;
          created_at?: string;
          created_by?: string | null;
          id?: string;
          kind?: Database['public']['Enums']['algorithm_kind'];
          note?: string | null;
          version?: number;
          weights?: NonNullable<Json>;
        };
        Relationships: [
          {
            foreignKeyName: 'algorithm_configs_created_by_fkey';
            columns: ['created_by'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      app_settings: {
        Row: {
          key: string;
          updated_at: string;
          updated_by: string | null;
          value: NonNullable<Json>;
        };
        ComputedFields: never;
        Insert: {
          key: string;
          updated_at?: string;
          updated_by?: string | null;
          value: NonNullable<Json>;
        };
        Update: {
          key?: string;
          updated_at?: string;
          updated_by?: string | null;
          value?: NonNullable<Json>;
        };
        Relationships: [
          {
            foreignKeyName: 'app_settings_updated_by_fkey';
            columns: ['updated_by'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      applications: {
        Row: {
          cities_other: string | null;
          cities_visited: string[];
          code_entered: string | null;
          created_at: string;
          email: string;
          full_name: string;
          home_city_id: string | null;
          home_city_other: string | null;
          id: string;
          internal_note: string | null;
          invite_code_id: string | null;
          join_expires_at: string | null;
          join_token_hash: string | null;
          member_id: string | null;
          phone: string | null;
          reviewed_at: string | null;
          reviewed_by: string | null;
          status: Database['public']['Enums']['application_status'];
          travel_frequency: Database['public']['Enums']['travel_frequency'] | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          cities_other?: string | null;
          cities_visited?: string[];
          code_entered?: string | null;
          created_at?: string;
          email: string;
          full_name: string;
          home_city_id?: string | null;
          home_city_other?: string | null;
          id?: string;
          internal_note?: string | null;
          invite_code_id?: string | null;
          join_expires_at?: string | null;
          join_token_hash?: string | null;
          member_id?: string | null;
          phone?: string | null;
          reviewed_at?: string | null;
          reviewed_by?: string | null;
          status?: Database['public']['Enums']['application_status'];
          travel_frequency?: Database['public']['Enums']['travel_frequency'] | null;
          updated_at?: string;
        };
        Update: {
          cities_other?: string | null;
          cities_visited?: string[];
          code_entered?: string | null;
          created_at?: string;
          email?: string;
          full_name?: string;
          home_city_id?: string | null;
          home_city_other?: string | null;
          id?: string;
          internal_note?: string | null;
          invite_code_id?: string | null;
          join_expires_at?: string | null;
          join_token_hash?: string | null;
          member_id?: string | null;
          phone?: string | null;
          reviewed_at?: string | null;
          reviewed_by?: string | null;
          status?: Database['public']['Enums']['application_status'];
          travel_frequency?: Database['public']['Enums']['travel_frequency'] | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'applications_home_city_id_fkey';
            columns: ['home_city_id'];
            isOneToOne: false;
            referencedRelation: 'cities';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'applications_invite_code_id_fkey';
            columns: ['invite_code_id'];
            isOneToOne: false;
            referencedRelation: 'invite_codes';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'applications_member_id_fkey';
            columns: ['member_id'];
            isOneToOne: false;
            referencedRelation: 'members';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'applications_reviewed_by_fkey';
            columns: ['reviewed_by'];
            isOneToOne: false;
            referencedRelation: 'staff';
            referencedColumns: ['profile_id'];
          },
        ];
      };
      audit_log: {
        Row: {
          action: string;
          actor_id: string | null;
          actor_roles: string[];
          created_at: string;
          entity: string | null;
          entity_id: string | null;
          id: number;
          member_id: string | null;
          metadata: NonNullable<Json>;
        };
        ComputedFields: never;
        Insert: {
          action: string;
          actor_id?: string | null;
          actor_roles?: string[];
          created_at?: string;
          entity?: string | null;
          entity_id?: string | null;
          id?: never;
          member_id?: string | null;
          metadata?: NonNullable<Json>;
        };
        Update: {
          action?: string;
          actor_id?: string | null;
          actor_roles?: string[];
          created_at?: string;
          entity?: string | null;
          entity_id?: string | null;
          id?: never;
          member_id?: string | null;
          metadata?: NonNullable<Json>;
        };
        Relationships: [];
      };
      booking_internal: {
        Row: {
          booking_id: string;
          commission_currency: string | null;
          contact_id: string | null;
          created_at: string;
          expected_commission: number | null;
          notes: string | null;
          updated_at: string;
          used_guarantee: boolean;
        };
        ComputedFields: never;
        Insert: {
          booking_id: string;
          commission_currency?: string | null;
          contact_id?: string | null;
          created_at?: string;
          expected_commission?: number | null;
          notes?: string | null;
          updated_at?: string;
          used_guarantee?: boolean;
        };
        Update: {
          booking_id?: string;
          commission_currency?: string | null;
          contact_id?: string | null;
          created_at?: string;
          expected_commission?: number | null;
          notes?: string | null;
          updated_at?: string;
          used_guarantee?: boolean;
        };
        Relationships: [
          {
            foreignKeyName: 'booking_internal_booking_id_fkey';
            columns: ['booking_id'];
            isOneToOne: true;
            referencedRelation: 'bookings';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'booking_internal_contact_id_fkey';
            columns: ['contact_id'];
            isOneToOne: false;
            referencedRelation: 'contacts';
            referencedColumns: ['id'];
          },
        ];
      };
      bookings: {
        Row: {
          address: string | null;
          cancellation_terms: string | null;
          city_id: string;
          created_at: string;
          created_by: string | null;
          dress_code: string | null;
          ends_at: string | null;
          id: string;
          lat: number | null;
          lng: number | null;
          member_id: string;
          name_on_list: string | null;
          note: string | null;
          onsite_contact_name: string | null;
          onsite_contact_phone: string | null;
          option_id: string | null;
          party_size: number | null;
          request_id: string | null;
          starts_at: string;
          status: Database['public']['Enums']['booking_status'];
          timezone: string;
          title: string;
          trip_id: string | null;
          updated_at: string;
          venue_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          address?: string | null;
          cancellation_terms?: string | null;
          city_id: string;
          created_at?: string;
          created_by?: string | null;
          dress_code?: string | null;
          ends_at?: string | null;
          id?: string;
          lat?: number | null;
          lng?: number | null;
          member_id: string;
          name_on_list?: string | null;
          note?: string | null;
          onsite_contact_name?: string | null;
          onsite_contact_phone?: string | null;
          option_id?: string | null;
          party_size?: number | null;
          request_id?: string | null;
          starts_at: string;
          status?: Database['public']['Enums']['booking_status'];
          timezone: string;
          title: string;
          trip_id?: string | null;
          updated_at?: string;
          venue_id?: string | null;
        };
        Update: {
          address?: string | null;
          cancellation_terms?: string | null;
          city_id?: string;
          created_at?: string;
          created_by?: string | null;
          dress_code?: string | null;
          ends_at?: string | null;
          id?: string;
          lat?: number | null;
          lng?: number | null;
          member_id?: string;
          name_on_list?: string | null;
          note?: string | null;
          onsite_contact_name?: string | null;
          onsite_contact_phone?: string | null;
          option_id?: string | null;
          party_size?: number | null;
          request_id?: string | null;
          starts_at?: string;
          status?: Database['public']['Enums']['booking_status'];
          timezone?: string;
          title?: string;
          trip_id?: string | null;
          updated_at?: string;
          venue_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'bookings_city_id_fkey';
            columns: ['city_id'];
            isOneToOne: false;
            referencedRelation: 'cities';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'bookings_created_by_fkey';
            columns: ['created_by'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'bookings_member_id_fkey';
            columns: ['member_id'];
            isOneToOne: false;
            referencedRelation: 'members';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'bookings_option_id_fkey';
            columns: ['option_id'];
            isOneToOne: false;
            referencedRelation: 'request_options';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'bookings_request_id_fkey';
            columns: ['request_id'];
            isOneToOne: false;
            referencedRelation: 'request_queue';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'bookings_request_id_fkey';
            columns: ['request_id'];
            isOneToOne: false;
            referencedRelation: 'requests';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'bookings_trip_id_fkey';
            columns: ['trip_id'];
            isOneToOne: false;
            referencedRelation: 'trips';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'bookings_venue_id_fkey';
            columns: ['venue_id'];
            isOneToOne: false;
            referencedRelation: 'venues';
            referencedColumns: ['id'];
          },
        ];
      };
      cities: {
        Row: {
          active_months: number[];
          country_code: string;
          created_at: string;
          currency: string;
          hero_image_path: string | null;
          id: string;
          lat: number | null;
          launch_status: Database['public']['Enums']['city_launch_status'];
          lng: number | null;
          name: string;
          slug: string;
          sort_order: number;
          timezone: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          active_months?: number[];
          country_code: string;
          created_at?: string;
          currency: string;
          hero_image_path?: string | null;
          id?: string;
          lat?: number | null;
          launch_status?: Database['public']['Enums']['city_launch_status'];
          lng?: number | null;
          name: string;
          slug: string;
          sort_order?: number;
          timezone: string;
          updated_at?: string;
        };
        Update: {
          active_months?: number[];
          country_code?: string;
          created_at?: string;
          currency?: string;
          hero_image_path?: string | null;
          id?: string;
          lat?: number | null;
          launch_status?: Database['public']['Enums']['city_launch_status'];
          lng?: number | null;
          name?: string;
          slug?: string;
          sort_order?: number;
          timezone?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      concierge_assignments: {
        Row: {
          assigned_by: string | null;
          breakdown: NonNullable<Json>;
          candidates: NonNullable<Json>;
          config_id: string | null;
          created_at: string;
          ended_at: string | null;
          id: string;
          method: Database['public']['Enums']['assignment_method'];
          reason: string | null;
          score: number | null;
          staff_id: string;
          status: Database['public']['Enums']['assignment_status'];
          trip_id: string;
        };
        ComputedFields: never;
        Insert: {
          assigned_by?: string | null;
          breakdown?: NonNullable<Json>;
          candidates?: NonNullable<Json>;
          config_id?: string | null;
          created_at?: string;
          ended_at?: string | null;
          id?: string;
          method: Database['public']['Enums']['assignment_method'];
          reason?: string | null;
          score?: number | null;
          staff_id: string;
          status?: Database['public']['Enums']['assignment_status'];
          trip_id: string;
        };
        Update: {
          assigned_by?: string | null;
          breakdown?: NonNullable<Json>;
          candidates?: NonNullable<Json>;
          config_id?: string | null;
          created_at?: string;
          ended_at?: string | null;
          id?: string;
          method?: Database['public']['Enums']['assignment_method'];
          reason?: string | null;
          score?: number | null;
          staff_id?: string;
          status?: Database['public']['Enums']['assignment_status'];
          trip_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'concierge_assignments_assigned_by_fkey';
            columns: ['assigned_by'];
            isOneToOne: false;
            referencedRelation: 'staff';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'concierge_assignments_config_id_fkey';
            columns: ['config_id'];
            isOneToOne: false;
            referencedRelation: 'algorithm_configs';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'concierge_assignments_staff_id_fkey';
            columns: ['staff_id'];
            isOneToOne: false;
            referencedRelation: 'staff';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'concierge_assignments_trip_id_fkey';
            columns: ['trip_id'];
            isOneToOne: false;
            referencedRelation: 'trips';
            referencedColumns: ['id'];
          },
        ];
      };
      concierge_change_requests: {
        Row: {
          created_at: string;
          from_staff_id: string | null;
          id: string;
          member_id: string;
          new_assignment_id: string | null;
          reason: string | null;
          resolved_at: string | null;
          resolved_by: string | null;
          status: Database['public']['Enums']['change_request_status'];
          trip_id: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          from_staff_id?: string | null;
          id?: string;
          member_id: string;
          new_assignment_id?: string | null;
          reason?: string | null;
          resolved_at?: string | null;
          resolved_by?: string | null;
          status?: Database['public']['Enums']['change_request_status'];
          trip_id: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          from_staff_id?: string | null;
          id?: string;
          member_id?: string;
          new_assignment_id?: string | null;
          reason?: string | null;
          resolved_at?: string | null;
          resolved_by?: string | null;
          status?: Database['public']['Enums']['change_request_status'];
          trip_id?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'concierge_change_requests_from_staff_id_fkey';
            columns: ['from_staff_id'];
            isOneToOne: false;
            referencedRelation: 'staff';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'concierge_change_requests_member_id_fkey';
            columns: ['member_id'];
            isOneToOne: false;
            referencedRelation: 'members';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'concierge_change_requests_new_assignment_id_fkey';
            columns: ['new_assignment_id'];
            isOneToOne: false;
            referencedRelation: 'concierge_assignments';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'concierge_change_requests_resolved_by_fkey';
            columns: ['resolved_by'];
            isOneToOne: false;
            referencedRelation: 'staff';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'concierge_change_requests_trip_id_fkey';
            columns: ['trip_id'];
            isOneToOne: false;
            referencedRelation: 'trips';
            referencedColumns: ['id'];
          },
        ];
      };
      concierge_ratings: {
        Row: {
          booking_id: string | null;
          created_at: string;
          id: string;
          member_id: string | null;
          note: string | null;
          score: number;
          staff_id: string;
        };
        ComputedFields: never;
        Insert: {
          booking_id?: string | null;
          created_at?: string;
          id?: string;
          member_id?: string | null;
          note?: string | null;
          score: number;
          staff_id: string;
        };
        Update: {
          booking_id?: string | null;
          created_at?: string;
          id?: string;
          member_id?: string | null;
          note?: string | null;
          score?: number;
          staff_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'concierge_ratings_booking_id_fkey';
            columns: ['booking_id'];
            isOneToOne: true;
            referencedRelation: 'bookings';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'concierge_ratings_member_id_fkey';
            columns: ['member_id'];
            isOneToOne: false;
            referencedRelation: 'members';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'concierge_ratings_staff_id_fkey';
            columns: ['staff_id'];
            isOneToOne: false;
            referencedRelation: 'staff';
            referencedColumns: ['profile_id'];
          },
        ];
      };
      contacts: {
        Row: {
          created_at: string;
          email: string | null;
          id: string;
          is_primary: boolean;
          name: string;
          notes: string | null;
          partner_id: string | null;
          phone: string | null;
          preferred_channel: Database['public']['Enums']['contact_channel'] | null;
          role: string | null;
          updated_at: string;
          venue_id: string | null;
          whatsapp: string | null;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          email?: string | null;
          id?: string;
          is_primary?: boolean;
          name: string;
          notes?: string | null;
          partner_id?: string | null;
          phone?: string | null;
          preferred_channel?: Database['public']['Enums']['contact_channel'] | null;
          role?: string | null;
          updated_at?: string;
          venue_id?: string | null;
          whatsapp?: string | null;
        };
        Update: {
          created_at?: string;
          email?: string | null;
          id?: string;
          is_primary?: boolean;
          name?: string;
          notes?: string | null;
          partner_id?: string | null;
          phone?: string | null;
          preferred_channel?: Database['public']['Enums']['contact_channel'] | null;
          role?: string | null;
          updated_at?: string;
          venue_id?: string | null;
          whatsapp?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'contacts_partner_id_fkey';
            columns: ['partner_id'];
            isOneToOne: false;
            referencedRelation: 'partners';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'contacts_venue_id_fkey';
            columns: ['venue_id'];
            isOneToOne: false;
            referencedRelation: 'venues';
            referencedColumns: ['id'];
          },
        ];
      };
      insiders: {
        Row: {
          active: boolean;
          city_id: string;
          created_at: string;
          email: string | null;
          id: string;
          name: string;
          notes: string | null;
          phone: string | null;
          public_label: string;
          relationship_owner_id: string | null;
          role: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          active?: boolean;
          city_id: string;
          created_at?: string;
          email?: string | null;
          id?: string;
          name: string;
          notes?: string | null;
          phone?: string | null;
          public_label: string;
          relationship_owner_id?: string | null;
          role: string;
          updated_at?: string;
        };
        Update: {
          active?: boolean;
          city_id?: string;
          created_at?: string;
          email?: string | null;
          id?: string;
          name?: string;
          notes?: string | null;
          phone?: string | null;
          public_label?: string;
          relationship_owner_id?: string | null;
          role?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'insiders_city_id_fkey';
            columns: ['city_id'];
            isOneToOne: false;
            referencedRelation: 'cities';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'insiders_relationship_owner_id_fkey';
            columns: ['relationship_owner_id'];
            isOneToOne: false;
            referencedRelation: 'staff';
            referencedColumns: ['profile_id'];
          },
        ];
      };
      invite_codes: {
        Row: {
          active: boolean;
          code: string;
          created_at: string;
          created_by: string | null;
          expires_at: string | null;
          id: string;
          max_uses: number | null;
          note: string | null;
          owner_member_id: string | null;
          updated_at: string;
          used_count: number;
        };
        ComputedFields: never;
        Insert: {
          active?: boolean;
          code: string;
          created_at?: string;
          created_by?: string | null;
          expires_at?: string | null;
          id?: string;
          max_uses?: number | null;
          note?: string | null;
          owner_member_id?: string | null;
          updated_at?: string;
          used_count?: number;
        };
        Update: {
          active?: boolean;
          code?: string;
          created_at?: string;
          created_by?: string | null;
          expires_at?: string | null;
          id?: string;
          max_uses?: number | null;
          note?: string | null;
          owner_member_id?: string | null;
          updated_at?: string;
          used_count?: number;
        };
        Relationships: [
          {
            foreignKeyName: 'invite_codes_created_by_fkey';
            columns: ['created_by'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'invite_codes_owner_member_id_fkey';
            columns: ['owner_member_id'];
            isOneToOne: false;
            referencedRelation: 'members';
            referencedColumns: ['profile_id'];
          },
        ];
      };
      member_exclusions: {
        Row: {
          created_at: string;
          id: string;
          member_id: string;
          note: string | null;
          tag_id: string | null;
          venue_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          member_id: string;
          note?: string | null;
          tag_id?: string | null;
          venue_id?: string | null;
        };
        Update: {
          created_at?: string;
          id?: string;
          member_id?: string;
          note?: string | null;
          tag_id?: string | null;
          venue_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'member_exclusions_member_id_fkey';
            columns: ['member_id'];
            isOneToOne: false;
            referencedRelation: 'members';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'member_exclusions_tag_id_fkey';
            columns: ['tag_id'];
            isOneToOne: false;
            referencedRelation: 'tags';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'member_exclusions_venue_id_fkey';
            columns: ['venue_id'];
            isOneToOne: false;
            referencedRelation: 'venues';
            referencedColumns: ['id'];
          },
        ];
      };
      member_notes: {
        Row: {
          author_id: string | null;
          body: string;
          created_at: string;
          id: string;
          member_id: string;
          pinned: boolean;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          author_id?: string | null;
          body: string;
          created_at?: string;
          id?: string;
          member_id: string;
          pinned?: boolean;
          updated_at?: string;
        };
        Update: {
          author_id?: string | null;
          body?: string;
          created_at?: string;
          id?: string;
          member_id?: string;
          pinned?: boolean;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'member_notes_author_id_fkey';
            columns: ['author_id'];
            isOneToOne: false;
            referencedRelation: 'staff';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'member_notes_member_id_fkey';
            columns: ['member_id'];
            isOneToOne: false;
            referencedRelation: 'members';
            referencedColumns: ['profile_id'];
          },
        ];
      };
      member_taste: {
        Row: {
          learned_weight: number;
          member_id: string;
          stated_weight: number;
          tag_id: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          learned_weight?: number;
          member_id: string;
          stated_weight?: number;
          tag_id: string;
          updated_at?: string;
        };
        Update: {
          learned_weight?: number;
          member_id?: string;
          stated_weight?: number;
          tag_id?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'member_taste_member_id_fkey';
            columns: ['member_id'];
            isOneToOne: false;
            referencedRelation: 'members';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'member_taste_tag_id_fkey';
            columns: ['tag_id'];
            isOneToOne: false;
            referencedRelation: 'tags';
            referencedColumns: ['id'];
          },
        ];
      };
      member_taste_answers: {
        Row: {
          answered_at: string;
          free_text: string | null;
          member_id: string;
          option_keys: string[];
          question_key: string;
        };
        ComputedFields: never;
        Insert: {
          answered_at?: string;
          free_text?: string | null;
          member_id: string;
          option_keys?: string[];
          question_key: string;
        };
        Update: {
          answered_at?: string;
          free_text?: string | null;
          member_id?: string;
          option_keys?: string[];
          question_key?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'member_taste_answers_member_id_fkey';
            columns: ['member_id'];
            isOneToOne: false;
            referencedRelation: 'members';
            referencedColumns: ['profile_id'];
          },
        ];
      };
      members: {
        Row: {
          application_id: string | null;
          booking_alias: string | null;
          created_at: string;
          frequent_city_ids: string[];
          home_city_id: string | null;
          home_city_other: string | null;
          languages: string[];
          lifestyle_manager_id: string | null;
          member_number: number;
          onboarded_at: string | null;
          profile_id: string;
          stripe_customer_id: string | null;
          travel_frequency: Database['public']['Enums']['travel_frequency'] | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          application_id?: string | null;
          booking_alias?: string | null;
          created_at?: string;
          frequent_city_ids?: string[];
          home_city_id?: string | null;
          home_city_other?: string | null;
          languages?: string[];
          lifestyle_manager_id?: string | null;
          member_number?: number;
          onboarded_at?: string | null;
          profile_id: string;
          stripe_customer_id?: string | null;
          travel_frequency?: Database['public']['Enums']['travel_frequency'] | null;
          updated_at?: string;
        };
        Update: {
          application_id?: string | null;
          booking_alias?: string | null;
          created_at?: string;
          frequent_city_ids?: string[];
          home_city_id?: string | null;
          home_city_other?: string | null;
          languages?: string[];
          lifestyle_manager_id?: string | null;
          member_number?: number;
          onboarded_at?: string | null;
          profile_id?: string;
          stripe_customer_id?: string | null;
          travel_frequency?: Database['public']['Enums']['travel_frequency'] | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'members_application_fk';
            columns: ['application_id'];
            isOneToOne: false;
            referencedRelation: 'applications';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'members_home_city_id_fkey';
            columns: ['home_city_id'];
            isOneToOne: false;
            referencedRelation: 'cities';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'members_lifestyle_manager_id_fkey';
            columns: ['lifestyle_manager_id'];
            isOneToOne: false;
            referencedRelation: 'staff';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'members_profile_id_fkey';
            columns: ['profile_id'];
            isOneToOne: true;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      membership_tiers: {
        Row: {
          active: boolean;
          created_at: string;
          description: string | null;
          id: string;
          name: string;
          slug: string;
          sort_order: number;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          active?: boolean;
          created_at?: string;
          description?: string | null;
          id?: string;
          name: string;
          slug: string;
          sort_order?: number;
          updated_at?: string;
        };
        Update: {
          active?: boolean;
          created_at?: string;
          description?: string | null;
          id?: string;
          name?: string;
          slug?: string;
          sort_order?: number;
          updated_at?: string;
        };
        Relationships: [];
      };
      memberships: {
        Row: {
          cancel_at_period_end: boolean;
          created_at: string;
          current_period_end: string | null;
          ended_at: string | null;
          id: string;
          member_id: string;
          source: Database['public']['Enums']['membership_source'];
          started_at: string;
          status: Database['public']['Enums']['membership_status'];
          stripe_subscription_id: string | null;
          tier_id: string;
          tier_price_id: string | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          cancel_at_period_end?: boolean;
          created_at?: string;
          current_period_end?: string | null;
          ended_at?: string | null;
          id?: string;
          member_id: string;
          source: Database['public']['Enums']['membership_source'];
          started_at?: string;
          status: Database['public']['Enums']['membership_status'];
          stripe_subscription_id?: string | null;
          tier_id: string;
          tier_price_id?: string | null;
          updated_at?: string;
        };
        Update: {
          cancel_at_period_end?: boolean;
          created_at?: string;
          current_period_end?: string | null;
          ended_at?: string | null;
          id?: string;
          member_id?: string;
          source?: Database['public']['Enums']['membership_source'];
          started_at?: string;
          status?: Database['public']['Enums']['membership_status'];
          stripe_subscription_id?: string | null;
          tier_id?: string;
          tier_price_id?: string | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'memberships_member_id_fkey';
            columns: ['member_id'];
            isOneToOne: false;
            referencedRelation: 'members';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'memberships_tier_id_fkey';
            columns: ['tier_id'];
            isOneToOne: false;
            referencedRelation: 'membership_tiers';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'memberships_tier_price_id_fkey';
            columns: ['tier_price_id'];
            isOneToOne: false;
            referencedRelation: 'tier_prices';
            referencedColumns: ['id'];
          },
        ];
      };
      messages: {
        Row: {
          body: string | null;
          booking_id: string | null;
          created_at: string;
          id: string;
          internal: boolean;
          kind: Database['public']['Enums']['message_kind'];
          request_id: string;
          sender_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          body?: string | null;
          booking_id?: string | null;
          created_at?: string;
          id?: string;
          internal?: boolean;
          kind?: Database['public']['Enums']['message_kind'];
          request_id: string;
          sender_id?: string | null;
        };
        Update: {
          body?: string | null;
          booking_id?: string | null;
          created_at?: string;
          id?: string;
          internal?: boolean;
          kind?: Database['public']['Enums']['message_kind'];
          request_id?: string;
          sender_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'messages_booking_fk';
            columns: ['booking_id'];
            isOneToOne: false;
            referencedRelation: 'bookings';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'messages_request_id_fkey';
            columns: ['request_id'];
            isOneToOne: false;
            referencedRelation: 'request_queue';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'messages_request_id_fkey';
            columns: ['request_id'];
            isOneToOne: false;
            referencedRelation: 'requests';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'messages_sender_id_fkey';
            columns: ['sender_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      notification_log: {
        Row: {
          error: string | null;
          id: string;
          kind: Database['public']['Enums']['notification_kind'];
          profile_id: string;
          ref_id: string;
          sent_at: string;
          status: string;
          variant: string;
        };
        ComputedFields: never;
        Insert: {
          error?: string | null;
          id?: string;
          kind: Database['public']['Enums']['notification_kind'];
          profile_id: string;
          ref_id: string;
          sent_at?: string;
          status?: string;
          variant?: string;
        };
        Update: {
          error?: string | null;
          id?: string;
          kind?: Database['public']['Enums']['notification_kind'];
          profile_id?: string;
          ref_id?: string;
          sent_at?: string;
          status?: string;
          variant?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'notification_log_profile_id_fkey';
            columns: ['profile_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      notification_prefs: {
        Row: {
          confirmations: boolean;
          messages: boolean;
          options: boolean;
          profile_id: string;
          reminders: boolean;
          show_previews: boolean;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          confirmations?: boolean;
          messages?: boolean;
          options?: boolean;
          profile_id: string;
          reminders?: boolean;
          show_previews?: boolean;
          updated_at?: string;
        };
        Update: {
          confirmations?: boolean;
          messages?: boolean;
          options?: boolean;
          profile_id?: string;
          reminders?: boolean;
          show_previews?: boolean;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'notification_prefs_profile_id_fkey';
            columns: ['profile_id'];
            isOneToOne: true;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      partner_agreements: {
        Row: {
          commission_pct: number | null;
          created_at: string;
          ends_on: string | null;
          guaranteed_tables_per_night: number | null;
          id: string;
          lead_time_hours: number | null;
          max_party_size: number | null;
          partner_id: string;
          starts_on: string | null;
          status: Database['public']['Enums']['agreement_status'];
          terms: string | null;
          updated_at: string;
          venue_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          commission_pct?: number | null;
          created_at?: string;
          ends_on?: string | null;
          guaranteed_tables_per_night?: number | null;
          id?: string;
          lead_time_hours?: number | null;
          max_party_size?: number | null;
          partner_id: string;
          starts_on?: string | null;
          status?: Database['public']['Enums']['agreement_status'];
          terms?: string | null;
          updated_at?: string;
          venue_id?: string | null;
        };
        Update: {
          commission_pct?: number | null;
          created_at?: string;
          ends_on?: string | null;
          guaranteed_tables_per_night?: number | null;
          id?: string;
          lead_time_hours?: number | null;
          max_party_size?: number | null;
          partner_id?: string;
          starts_on?: string | null;
          status?: Database['public']['Enums']['agreement_status'];
          terms?: string | null;
          updated_at?: string;
          venue_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'partner_agreements_partner_id_fkey';
            columns: ['partner_id'];
            isOneToOne: false;
            referencedRelation: 'partners';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'partner_agreements_venue_id_fkey';
            columns: ['venue_id'];
            isOneToOne: false;
            referencedRelation: 'venues';
            referencedColumns: ['id'];
          },
        ];
      };
      partners: {
        Row: {
          active: boolean;
          created_at: string;
          id: string;
          kind: Database['public']['Enums']['partner_kind'];
          name: string;
          notes: string | null;
          relationship_owner_id: string | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          active?: boolean;
          created_at?: string;
          id?: string;
          kind?: Database['public']['Enums']['partner_kind'];
          name: string;
          notes?: string | null;
          relationship_owner_id?: string | null;
          updated_at?: string;
        };
        Update: {
          active?: boolean;
          created_at?: string;
          id?: string;
          kind?: Database['public']['Enums']['partner_kind'];
          name?: string;
          notes?: string | null;
          relationship_owner_id?: string | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'partners_relationship_owner_id_fkey';
            columns: ['relationship_owner_id'];
            isOneToOne: false;
            referencedRelation: 'staff';
            referencedColumns: ['profile_id'];
          },
        ];
      };
      profiles: {
        Row: {
          created_at: string;
          email: string;
          full_name: string;
          id: string;
          kind: Database['public']['Enums']['profile_kind'];
          phone: string | null;
          preferred_name: string | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          email: string;
          full_name: string;
          id: string;
          kind: Database['public']['Enums']['profile_kind'];
          phone?: string | null;
          preferred_name?: string | null;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          email?: string;
          full_name?: string;
          id?: string;
          kind?: Database['public']['Enums']['profile_kind'];
          phone?: string | null;
          preferred_name?: string | null;
          updated_at?: string;
        };
        Relationships: [];
      };
      push_tokens: {
        Row: {
          app_version: string | null;
          created_at: string;
          id: string;
          last_seen_at: string;
          profile_id: string;
          token: string;
        };
        ComputedFields: never;
        Insert: {
          app_version?: string | null;
          created_at?: string;
          id?: string;
          last_seen_at?: string;
          profile_id: string;
          token: string;
        };
        Update: {
          app_version?: string | null;
          created_at?: string;
          id?: string;
          last_seen_at?: string;
          profile_id?: string;
          token?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'push_tokens_profile_id_fkey';
            columns: ['profile_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      reply_templates: {
        Row: {
          body: string;
          city_id: string | null;
          created_at: string;
          id: string;
          owner_id: string | null;
          request_type: Database['public']['Enums']['request_type'] | null;
          title: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          body: string;
          city_id?: string | null;
          created_at?: string;
          id?: string;
          owner_id?: string | null;
          request_type?: Database['public']['Enums']['request_type'] | null;
          title: string;
          updated_at?: string;
        };
        Update: {
          body?: string;
          city_id?: string | null;
          created_at?: string;
          id?: string;
          owner_id?: string | null;
          request_type?: Database['public']['Enums']['request_type'] | null;
          title?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'reply_templates_city_id_fkey';
            columns: ['city_id'];
            isOneToOne: false;
            referencedRelation: 'cities';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'reply_templates_owner_id_fkey';
            columns: ['owner_id'];
            isOneToOne: false;
            referencedRelation: 'staff';
            referencedColumns: ['profile_id'];
          },
        ];
      };
      request_events: {
        Row: {
          actor_id: string | null;
          created_at: string;
          from_status: Database['public']['Enums']['request_status'] | null;
          id: string;
          note: string | null;
          request_id: string;
          to_status: Database['public']['Enums']['request_status'];
        };
        ComputedFields: never;
        Insert: {
          actor_id?: string | null;
          created_at?: string;
          from_status?: Database['public']['Enums']['request_status'] | null;
          id?: string;
          note?: string | null;
          request_id: string;
          to_status: Database['public']['Enums']['request_status'];
        };
        Update: {
          actor_id?: string | null;
          created_at?: string;
          from_status?: Database['public']['Enums']['request_status'] | null;
          id?: string;
          note?: string | null;
          request_id?: string;
          to_status?: Database['public']['Enums']['request_status'];
        };
        Relationships: [
          {
            foreignKeyName: 'request_events_actor_id_fkey';
            columns: ['actor_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'request_events_request_id_fkey';
            columns: ['request_id'];
            isOneToOne: false;
            referencedRelation: 'request_queue';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'request_events_request_id_fkey';
            columns: ['request_id'];
            isOneToOne: false;
            referencedRelation: 'requests';
            referencedColumns: ['id'];
          },
        ];
      };
      request_options: {
        Row: {
          created_at: string;
          description: string | null;
          hold_until: string | null;
          id: string;
          image_path: string | null;
          message_id: string | null;
          position: number;
          price_note: string | null;
          request_id: string;
          selected_at: string | null;
          starts_at: string | null;
          status: Database['public']['Enums']['option_status'];
          timezone: string;
          title: string;
          updated_at: string;
          venue_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          description?: string | null;
          hold_until?: string | null;
          id?: string;
          image_path?: string | null;
          message_id?: string | null;
          position: number;
          price_note?: string | null;
          request_id: string;
          selected_at?: string | null;
          starts_at?: string | null;
          status?: Database['public']['Enums']['option_status'];
          timezone?: string;
          title: string;
          updated_at?: string;
          venue_id?: string | null;
        };
        Update: {
          created_at?: string;
          description?: string | null;
          hold_until?: string | null;
          id?: string;
          image_path?: string | null;
          message_id?: string | null;
          position?: number;
          price_note?: string | null;
          request_id?: string;
          selected_at?: string | null;
          starts_at?: string | null;
          status?: Database['public']['Enums']['option_status'];
          timezone?: string;
          title?: string;
          updated_at?: string;
          venue_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'request_options_message_id_fkey';
            columns: ['message_id'];
            isOneToOne: false;
            referencedRelation: 'messages';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'request_options_request_id_fkey';
            columns: ['request_id'];
            isOneToOne: false;
            referencedRelation: 'request_queue';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'request_options_request_id_fkey';
            columns: ['request_id'];
            isOneToOne: false;
            referencedRelation: 'requests';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'request_options_venue_id_fkey';
            columns: ['venue_id'];
            isOneToOne: false;
            referencedRelation: 'venues';
            referencedColumns: ['id'];
          },
        ];
      };
      request_reads: {
        Row: {
          last_read_at: string;
          profile_id: string;
          request_id: string;
        };
        ComputedFields: never;
        Insert: {
          last_read_at?: string;
          profile_id: string;
          request_id: string;
        };
        Update: {
          last_read_at?: string;
          profile_id?: string;
          request_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'request_reads_profile_id_fkey';
            columns: ['profile_id'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'request_reads_request_id_fkey';
            columns: ['request_id'];
            isOneToOne: false;
            referencedRelation: 'request_queue';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'request_reads_request_id_fkey';
            columns: ['request_id'];
            isOneToOne: false;
            referencedRelation: 'requests';
            referencedColumns: ['id'];
          },
        ];
      };
      requests: {
        Row: {
          assignee_id: string | null;
          body: string | null;
          budget_level: number | null;
          budget_note: string | null;
          city_id: string | null;
          closed_at: string | null;
          created_at: string;
          desired_at: string | null;
          desired_date: string | null;
          first_response_at: string | null;
          first_response_due_at: string | null;
          flexibility: Database['public']['Enums']['flexibility'] | null;
          id: string;
          is_conversation: boolean;
          last_message_at: string | null;
          member_id: string;
          party_size: number | null;
          resolution_due_at: string | null;
          status: Database['public']['Enums']['request_status'];
          timezone: string;
          title: string;
          trip_id: string | null;
          type: Database['public']['Enums']['request_type'] | null;
          unfulfilled_reason: string | null;
          updated_at: string;
          venue_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          assignee_id?: string | null;
          body?: string | null;
          budget_level?: number | null;
          budget_note?: string | null;
          city_id?: string | null;
          closed_at?: string | null;
          created_at?: string;
          desired_at?: string | null;
          desired_date?: string | null;
          first_response_at?: string | null;
          first_response_due_at?: string | null;
          flexibility?: Database['public']['Enums']['flexibility'] | null;
          id?: string;
          is_conversation?: boolean;
          last_message_at?: string | null;
          member_id: string;
          party_size?: number | null;
          resolution_due_at?: string | null;
          status?: Database['public']['Enums']['request_status'];
          timezone?: string;
          title?: string;
          trip_id?: string | null;
          type?: Database['public']['Enums']['request_type'] | null;
          unfulfilled_reason?: string | null;
          updated_at?: string;
          venue_id?: string | null;
        };
        Update: {
          assignee_id?: string | null;
          body?: string | null;
          budget_level?: number | null;
          budget_note?: string | null;
          city_id?: string | null;
          closed_at?: string | null;
          created_at?: string;
          desired_at?: string | null;
          desired_date?: string | null;
          first_response_at?: string | null;
          first_response_due_at?: string | null;
          flexibility?: Database['public']['Enums']['flexibility'] | null;
          id?: string;
          is_conversation?: boolean;
          last_message_at?: string | null;
          member_id?: string;
          party_size?: number | null;
          resolution_due_at?: string | null;
          status?: Database['public']['Enums']['request_status'];
          timezone?: string;
          title?: string;
          trip_id?: string | null;
          type?: Database['public']['Enums']['request_type'] | null;
          unfulfilled_reason?: string | null;
          updated_at?: string;
          venue_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'requests_assignee_id_fkey';
            columns: ['assignee_id'];
            isOneToOne: false;
            referencedRelation: 'staff';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'requests_city_id_fkey';
            columns: ['city_id'];
            isOneToOne: false;
            referencedRelation: 'cities';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'requests_member_id_fkey';
            columns: ['member_id'];
            isOneToOne: false;
            referencedRelation: 'members';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'requests_trip_id_fkey';
            columns: ['trip_id'];
            isOneToOne: false;
            referencedRelation: 'trips';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'requests_venue_id_fkey';
            columns: ['venue_id'];
            isOneToOne: false;
            referencedRelation: 'venues';
            referencedColumns: ['id'];
          },
        ];
      };
      saved_venues: {
        Row: {
          created_at: string;
          member_id: string;
          venue_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          member_id: string;
          venue_id: string;
        };
        Update: {
          created_at?: string;
          member_id?: string;
          venue_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'saved_venues_member_id_fkey';
            columns: ['member_id'];
            isOneToOne: false;
            referencedRelation: 'members';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'saved_venues_venue_id_fkey';
            columns: ['venue_id'];
            isOneToOne: false;
            referencedRelation: 'venues';
            referencedColumns: ['id'];
          },
        ];
      };
      staff: {
        Row: {
          active: boolean;
          bio: string | null;
          capacity: number;
          created_at: string;
          languages: string[];
          photo_path: string | null;
          profile_id: string;
          rating_avg: number | null;
          rating_count: number;
          roles: Database['public']['Enums']['staff_role'][];
          title: string | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          active?: boolean;
          bio?: string | null;
          capacity?: number;
          created_at?: string;
          languages?: string[];
          photo_path?: string | null;
          profile_id: string;
          rating_avg?: number | null;
          rating_count?: number;
          roles: Database['public']['Enums']['staff_role'][];
          title?: string | null;
          updated_at?: string;
        };
        Update: {
          active?: boolean;
          bio?: string | null;
          capacity?: number;
          created_at?: string;
          languages?: string[];
          photo_path?: string | null;
          profile_id?: string;
          rating_avg?: number | null;
          rating_count?: number;
          roles?: Database['public']['Enums']['staff_role'][];
          title?: string | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'staff_profile_id_fkey';
            columns: ['profile_id'];
            isOneToOne: true;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      staff_cities: {
        Row: {
          city_id: string;
          created_at: string;
          is_primary: boolean;
          staff_id: string;
        };
        ComputedFields: never;
        Insert: {
          city_id: string;
          created_at?: string;
          is_primary?: boolean;
          staff_id: string;
        };
        Update: {
          city_id?: string;
          created_at?: string;
          is_primary?: boolean;
          staff_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'staff_cities_city_id_fkey';
            columns: ['city_id'];
            isOneToOne: false;
            referencedRelation: 'cities';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'staff_cities_staff_id_fkey';
            columns: ['staff_id'];
            isOneToOne: false;
            referencedRelation: 'staff';
            referencedColumns: ['profile_id'];
          },
        ];
      };
      staff_specialties: {
        Row: {
          staff_id: string;
          tag_id: string;
          weight: number;
        };
        ComputedFields: never;
        Insert: {
          staff_id: string;
          tag_id: string;
          weight?: number;
        };
        Update: {
          staff_id?: string;
          tag_id?: string;
          weight?: number;
        };
        Relationships: [
          {
            foreignKeyName: 'staff_specialties_staff_id_fkey';
            columns: ['staff_id'];
            isOneToOne: false;
            referencedRelation: 'staff';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'staff_specialties_tag_id_fkey';
            columns: ['tag_id'];
            isOneToOne: false;
            referencedRelation: 'tags';
            referencedColumns: ['id'];
          },
        ];
      };
      staff_time_off: {
        Row: {
          created_at: string;
          during: unknown;
          id: string;
          note: string | null;
          staff_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          during: unknown;
          id?: string;
          note?: string | null;
          staff_id: string;
        };
        Update: {
          created_at?: string;
          during?: unknown;
          id?: string;
          note?: string | null;
          staff_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'staff_time_off_staff_id_fkey';
            columns: ['staff_id'];
            isOneToOne: false;
            referencedRelation: 'staff';
            referencedColumns: ['profile_id'];
          },
        ];
      };
      stripe_events: {
        Row: {
          id: string;
          processed_at: string;
          type: string;
        };
        ComputedFields: never;
        Insert: {
          id: string;
          processed_at?: string;
          type: string;
        };
        Update: {
          id?: string;
          processed_at?: string;
          type?: string;
        };
        Relationships: [];
      };
      tags: {
        Row: {
          active: boolean;
          created_at: string;
          dimension: Database['public']['Enums']['tag_dimension'];
          id: string;
          label: string;
          slug: string;
          sort_order: number;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          active?: boolean;
          created_at?: string;
          dimension: Database['public']['Enums']['tag_dimension'];
          id?: string;
          label: string;
          slug: string;
          sort_order?: number;
          updated_at?: string;
        };
        Update: {
          active?: boolean;
          created_at?: string;
          dimension?: Database['public']['Enums']['tag_dimension'];
          id?: string;
          label?: string;
          slug?: string;
          sort_order?: number;
          updated_at?: string;
        };
        Relationships: [];
      };
      tier_prices: {
        Row: {
          active: boolean;
          created_at: string;
          currency: string;
          id: string;
          interval: string;
          interval_count: number;
          lookup_key: string;
          sort_order: number;
          stripe_price_id: string | null;
          tier_id: string;
          unit_amount: number;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          active?: boolean;
          created_at?: string;
          currency: string;
          id?: string;
          interval: string;
          interval_count: number;
          lookup_key: string;
          sort_order?: number;
          stripe_price_id?: string | null;
          tier_id: string;
          unit_amount: number;
          updated_at?: string;
        };
        Update: {
          active?: boolean;
          created_at?: string;
          currency?: string;
          id?: string;
          interval?: string;
          interval_count?: number;
          lookup_key?: string;
          sort_order?: number;
          stripe_price_id?: string | null;
          tier_id?: string;
          unit_amount?: number;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'tier_prices_tier_id_fkey';
            columns: ['tier_id'];
            isOneToOne: false;
            referencedRelation: 'membership_tiers';
            referencedColumns: ['id'];
          },
        ];
      };
      trips: {
        Row: {
          city_concierge_id: string | null;
          city_id: string;
          created_at: string;
          ends_on: string;
          id: string;
          member_id: string;
          notes: string | null;
          party_size: number;
          purpose: Database['public']['Enums']['trip_purpose'];
          share_expires_at: string | null;
          share_token: string | null;
          starts_on: string;
          status: Database['public']['Enums']['trip_status'];
          travelling_with: Database['public']['Enums']['travelling_with'];
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          city_concierge_id?: string | null;
          city_id: string;
          created_at?: string;
          ends_on: string;
          id?: string;
          member_id: string;
          notes?: string | null;
          party_size?: number;
          purpose?: Database['public']['Enums']['trip_purpose'];
          share_expires_at?: string | null;
          share_token?: string | null;
          starts_on: string;
          status?: Database['public']['Enums']['trip_status'];
          travelling_with?: Database['public']['Enums']['travelling_with'];
          updated_at?: string;
        };
        Update: {
          city_concierge_id?: string | null;
          city_id?: string;
          created_at?: string;
          ends_on?: string;
          id?: string;
          member_id?: string;
          notes?: string | null;
          party_size?: number;
          purpose?: Database['public']['Enums']['trip_purpose'];
          share_expires_at?: string | null;
          share_token?: string | null;
          starts_on?: string;
          status?: Database['public']['Enums']['trip_status'];
          travelling_with?: Database['public']['Enums']['travelling_with'];
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'trips_city_concierge_id_fkey';
            columns: ['city_concierge_id'];
            isOneToOne: false;
            referencedRelation: 'staff';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'trips_city_id_fkey';
            columns: ['city_id'];
            isOneToOne: false;
            referencedRelation: 'cities';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'trips_member_id_fkey';
            columns: ['member_id'];
            isOneToOne: false;
            referencedRelation: 'members';
            referencedColumns: ['profile_id'];
          },
        ];
      };
      venue_imports: {
        Row: {
          city_id: string;
          created_at: string;
          created_count: number;
          error_count: number;
          errors: NonNullable<Json>;
          filename: string;
          id: string;
          row_count: number;
          status: Database['public']['Enums']['import_status'];
          updated_count: number;
          uploaded_by: string | null;
        };
        ComputedFields: never;
        Insert: {
          city_id: string;
          created_at?: string;
          created_count?: number;
          error_count?: number;
          errors?: NonNullable<Json>;
          filename: string;
          id?: string;
          row_count?: number;
          status: Database['public']['Enums']['import_status'];
          updated_count?: number;
          uploaded_by?: string | null;
        };
        Update: {
          city_id?: string;
          created_at?: string;
          created_count?: number;
          error_count?: number;
          errors?: NonNullable<Json>;
          filename?: string;
          id?: string;
          row_count?: number;
          status?: Database['public']['Enums']['import_status'];
          updated_count?: number;
          uploaded_by?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'venue_imports_city_id_fkey';
            columns: ['city_id'];
            isOneToOne: false;
            referencedRelation: 'cities';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'venue_imports_uploaded_by_fkey';
            columns: ['uploaded_by'];
            isOneToOne: false;
            referencedRelation: 'profiles';
            referencedColumns: ['id'];
          },
        ];
      };
      venue_photos: {
        Row: {
          alt: string | null;
          created_at: string;
          credit: string | null;
          height: number | null;
          id: string;
          sort_order: number;
          storage_path: string;
          venue_id: string;
          width: number | null;
        };
        ComputedFields: never;
        Insert: {
          alt?: string | null;
          created_at?: string;
          credit?: string | null;
          height?: number | null;
          id?: string;
          sort_order?: number;
          storage_path: string;
          venue_id: string;
          width?: number | null;
        };
        Update: {
          alt?: string | null;
          created_at?: string;
          credit?: string | null;
          height?: number | null;
          id?: string;
          sort_order?: number;
          storage_path?: string;
          venue_id?: string;
          width?: number | null;
        };
        Relationships: [
          {
            foreignKeyName: 'venue_photos_venue_id_fkey';
            columns: ['venue_id'];
            isOneToOne: false;
            referencedRelation: 'venues';
            referencedColumns: ['id'];
          },
        ];
      };
      venue_ratings: {
        Row: {
          booking_id: string | null;
          created_at: string;
          id: string;
          member_id: string | null;
          note: string | null;
          score: number;
          venue_id: string;
        };
        ComputedFields: never;
        Insert: {
          booking_id?: string | null;
          created_at?: string;
          id?: string;
          member_id?: string | null;
          note?: string | null;
          score: number;
          venue_id: string;
        };
        Update: {
          booking_id?: string | null;
          created_at?: string;
          id?: string;
          member_id?: string | null;
          note?: string | null;
          score?: number;
          venue_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: 'venue_ratings_booking_id_fkey';
            columns: ['booking_id'];
            isOneToOne: true;
            referencedRelation: 'bookings';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'venue_ratings_member_id_fkey';
            columns: ['member_id'];
            isOneToOne: false;
            referencedRelation: 'members';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'venue_ratings_venue_id_fkey';
            columns: ['venue_id'];
            isOneToOne: false;
            referencedRelation: 'venues';
            referencedColumns: ['id'];
          },
        ];
      };
      venue_tags: {
        Row: {
          tag_id: string;
          venue_id: string;
          weight: number;
        };
        ComputedFields: never;
        Insert: {
          tag_id: string;
          venue_id: string;
          weight?: number;
        };
        Update: {
          tag_id?: string;
          venue_id?: string;
          weight?: number;
        };
        Relationships: [
          {
            foreignKeyName: 'venue_tags_tag_id_fkey';
            columns: ['tag_id'];
            isOneToOne: false;
            referencedRelation: 'tags';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'venue_tags_venue_id_fkey';
            columns: ['venue_id'];
            isOneToOne: false;
            referencedRelation: 'venues';
            referencedColumns: ['id'];
          },
        ];
      };
      venues: {
        Row: {
          access_level: Database['public']['Enums']['access_level'];
          address: string | null;
          best_time: string | null;
          category: Database['public']['Enums']['venue_category'];
          city_id: string;
          created_at: string;
          dress_code: string | null;
          external_key: string | null;
          id: string;
          insider_id: string | null;
          insider_label: string | null;
          insider_note: string | null;
          instagram: string | null;
          lat: number | null;
          lng: number | null;
          name: string;
          neighbourhood: string | null;
          price_level: number | null;
          quality_score: number;
          rating_avg: number | null;
          rating_count: number;
          season_months: number[] | null;
          slug: string;
          status: Database['public']['Enums']['content_status'];
          summary: string | null;
          timezone: string;
          updated_at: string;
          website: string | null;
        };
        ComputedFields: never;
        Insert: {
          access_level?: Database['public']['Enums']['access_level'];
          address?: string | null;
          best_time?: string | null;
          category: Database['public']['Enums']['venue_category'];
          city_id: string;
          created_at?: string;
          dress_code?: string | null;
          external_key?: string | null;
          id?: string;
          insider_id?: string | null;
          insider_label?: string | null;
          insider_note?: string | null;
          instagram?: string | null;
          lat?: number | null;
          lng?: number | null;
          name: string;
          neighbourhood?: string | null;
          price_level?: number | null;
          quality_score?: number;
          rating_avg?: number | null;
          rating_count?: number;
          season_months?: number[] | null;
          slug: string;
          status?: Database['public']['Enums']['content_status'];
          summary?: string | null;
          timezone: string;
          updated_at?: string;
          website?: string | null;
        };
        Update: {
          access_level?: Database['public']['Enums']['access_level'];
          address?: string | null;
          best_time?: string | null;
          category?: Database['public']['Enums']['venue_category'];
          city_id?: string;
          created_at?: string;
          dress_code?: string | null;
          external_key?: string | null;
          id?: string;
          insider_id?: string | null;
          insider_label?: string | null;
          insider_note?: string | null;
          instagram?: string | null;
          lat?: number | null;
          lng?: number | null;
          name?: string;
          neighbourhood?: string | null;
          price_level?: number | null;
          quality_score?: number;
          rating_avg?: number | null;
          rating_count?: number;
          season_months?: number[] | null;
          slug?: string;
          status?: Database['public']['Enums']['content_status'];
          summary?: string | null;
          timezone?: string;
          updated_at?: string;
          website?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: 'venues_city_id_fkey';
            columns: ['city_id'];
            isOneToOne: false;
            referencedRelation: 'cities';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'venues_insider_id_fkey';
            columns: ['insider_id'];
            isOneToOne: false;
            referencedRelation: 'insiders';
            referencedColumns: ['id'];
          },
        ];
      };
    };
    Views: {
      request_queue: {
        Row: {
          assignee_id: string | null;
          assignee_name: string | null;
          city_id: string | null;
          city_name: string | null;
          created_at: string;
          desired_at: string | null;
          desired_date: string | null;
          first_response_at: string | null;
          id: string;
          is_conversation: boolean;
          last_message_at: string | null;
          member_id: string;
          member_name: string | null;
          party_size: number | null;
          sla_breached: boolean | null;
          sla_due_at: string | null;
          status: Database['public']['Enums']['request_status'];
          timezone: string;
          title: string;
          trip_id: string | null;
          type: Database['public']['Enums']['request_type'] | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: 'requests_assignee_id_fkey';
            columns: ['assignee_id'];
            isOneToOne: false;
            referencedRelation: 'staff';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'requests_city_id_fkey';
            columns: ['city_id'];
            isOneToOne: false;
            referencedRelation: 'cities';
            referencedColumns: ['id'];
          },
          {
            foreignKeyName: 'requests_member_id_fkey';
            columns: ['member_id'];
            isOneToOne: false;
            referencedRelation: 'members';
            referencedColumns: ['profile_id'];
          },
          {
            foreignKeyName: 'requests_trip_id_fkey';
            columns: ['trip_id'];
            isOneToOne: false;
            referencedRelation: 'trips';
            referencedColumns: ['id'];
          },
        ];
      };
    };
    Functions: {
      cancel_request: {
        Args: { p_request_id: string };
        Returns: {
          assignee_id: string | null;
          body: string | null;
          budget_level: number | null;
          budget_note: string | null;
          city_id: string | null;
          closed_at: string | null;
          created_at: string;
          desired_at: string | null;
          desired_date: string | null;
          first_response_at: string | null;
          first_response_due_at: string | null;
          flexibility: Database['public']['Enums']['flexibility'] | null;
          id: string;
          is_conversation: boolean;
          last_message_at: string | null;
          member_id: string;
          party_size: number | null;
          resolution_due_at: string | null;
          status: Database['public']['Enums']['request_status'];
          timezone: string;
          title: string;
          trip_id: string | null;
          type: Database['public']['Enums']['request_type'] | null;
          unfulfilled_reason: string | null;
          updated_at: string;
          venue_id: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'requests';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      get_member_360: { Args: { p_member_id: string }; Returns: Json };
      get_member_brief: { Args: { p_member_id: string; p_request_id?: string }; Returns: Json };
      mark_read: { Args: { p_request_id: string }; Returns: undefined };
      my_team: {
        Args: Record<PropertyKey, never>;
        Returns: {
          bio: string;
          city_id: string;
          city_name: string;
          full_name: string;
          languages: string[];
          photo_path: string;
          preferred_name: string;
          role: Database['public']['Enums']['staff_role'];
          staff_id: string;
          title: string;
          trip_id: string;
        }[];
      };
      select_option: {
        Args: { p_option_id: string };
        Returns: {
          created_at: string;
          description: string | null;
          hold_until: string | null;
          id: string;
          image_path: string | null;
          message_id: string | null;
          position: number;
          price_note: string | null;
          request_id: string;
          selected_at: string | null;
          starts_at: string | null;
          status: Database['public']['Enums']['option_status'];
          timezone: string;
          title: string;
          updated_at: string;
          venue_id: string | null;
        };
        SetofOptions: {
          from: '*';
          to: 'request_options';
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      share_trip: { Args: { p_enabled?: boolean; p_trip_id: string }; Returns: string };
      shared_itinerary: { Args: { p_token: string }; Returns: Json };
    };
    Enums: {
      access_level: 'open' | 'priority' | 'guaranteed';
      agreement_status: 'draft' | 'active' | 'paused' | 'ended';
      algorithm_kind: 'matching' | 'ranking' | 'learning';
      application_status: 'submitted' | 'approved' | 'declined' | 'joined' | 'expired';
      assignment_method: 'algorithm' | 'override' | 'member_request';
      assignment_status: 'active' | 'replaced' | 'ended';
      booking_status: 'confirmed' | 'cancelled' | 'completed' | 'no_show';
      change_request_status: 'open' | 'resolved' | 'declined';
      city_launch_status: 'hidden' | 'guides_only' | 'full_concierge';
      contact_channel: 'phone' | 'whatsapp' | 'email' | 'sms';
      content_status: 'draft' | 'published' | 'archived';
      flexibility: 'exact' | 'within_an_hour' | 'same_day' | 'any_day';
      import_status: 'validated' | 'applied' | 'failed';
      membership_source: 'stripe' | 'complimentary';
      membership_status: 'active' | 'past_due' | 'cancelling' | 'lapsed' | 'suspended';
      message_kind: 'text' | 'options' | 'confirmation' | 'system';
      notification_kind: 'message' | 'options' | 'confirmation' | 'reminder' | 'rating_prompt';
      option_status: 'offered' | 'selected' | 'declined' | 'withdrawn' | 'expired';
      partner_kind: 'venue' | 'group' | 'agency' | 'individual';
      profile_kind: 'member' | 'staff';
      request_status:
        | 'new'
        | 'in_progress'
        | 'options_sent'
        | 'confirmed'
        | 'completed'
        | 'unfulfilled'
        | 'cancelled';
      request_type:
        | 'dining'
        | 'nightlife'
        | 'stay'
        | 'culture'
        | 'guide'
        | 'experience'
        | 'transport'
        | 'wellness'
        | 'shopping'
        | 'other';
      staff_role: 'city_concierge' | 'lifestyle_manager' | 'admin';
      tag_dimension:
        | 'cuisine'
        | 'dining_style'
        | 'nightlife'
        | 'music'
        | 'spend'
        | 'pace'
        | 'interest'
        | 'dietary'
        | 'vibe';
      travel_frequency: 'weekly' | 'monthly' | 'quarterly' | 'occasionally';
      travelling_with: 'solo' | 'partner' | 'friends' | 'family' | 'colleagues';
      trip_purpose: 'leisure' | 'business' | 'celebration' | 'mixed';
      trip_status: 'upcoming' | 'in_progress' | 'completed' | 'cancelled';
      venue_category: 'restaurant' | 'bar' | 'club' | 'hotel' | 'museum' | 'guide' | 'experience';
    };
    CompositeTypes: {
      [_ in never]: never;
    };
  };
};

type DatabaseWithoutInternals = Omit<Database, '__InternalSupabase'>;

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, 'public'>];

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema['Tables'] & DefaultSchema['Views'])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions['schema']]['Tables'] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions['schema']]['Views'])
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions['schema']]['Tables'] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions['schema']]['Views'])[TableName] extends {
      Row: infer R;
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema['Tables'] & DefaultSchema['Views'])
    ? (DefaultSchema['Tables'] & DefaultSchema['Views'])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R;
      }
      ? R
      : never
    : never;

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    keyof DefaultSchema['Tables'] | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions['schema']]['Tables']
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions['schema']]['Tables'][TableName] extends {
      Insert: infer I;
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema['Tables']
    ? DefaultSchema['Tables'][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I;
      }
      ? I
      : never
    : never;

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    keyof DefaultSchema['Tables'] | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions['schema']]['Tables']
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions['schema']]['Tables'][TableName] extends {
      Update: infer U;
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema['Tables']
    ? DefaultSchema['Tables'][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U;
      }
      ? U
      : never
    : never;

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    keyof DefaultSchema['Enums'] | { schema: keyof DatabaseWithoutInternals },
  EnumName extends (DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions['schema']]['Enums']
    : never) = never,
> = DefaultSchemaEnumNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions['schema']]['Enums'][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema['Enums']
    ? DefaultSchema['Enums'][DefaultSchemaEnumNameOrOptions]
    : never;

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    keyof DefaultSchema['CompositeTypes'] | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends (PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions['schema']]['CompositeTypes']
    : never) = never,
> = PublicCompositeTypeNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions['schema']]['CompositeTypes'][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema['CompositeTypes']
    ? DefaultSchema['CompositeTypes'][PublicCompositeTypeNameOrOptions]
    : never;

export const Constants = {
  public: {
    Enums: {
      access_level: ['open', 'priority', 'guaranteed'],
      agreement_status: ['draft', 'active', 'paused', 'ended'],
      algorithm_kind: ['matching', 'ranking', 'learning'],
      application_status: ['submitted', 'approved', 'declined', 'joined', 'expired'],
      assignment_method: ['algorithm', 'override', 'member_request'],
      assignment_status: ['active', 'replaced', 'ended'],
      booking_status: ['confirmed', 'cancelled', 'completed', 'no_show'],
      change_request_status: ['open', 'resolved', 'declined'],
      city_launch_status: ['hidden', 'guides_only', 'full_concierge'],
      contact_channel: ['phone', 'whatsapp', 'email', 'sms'],
      content_status: ['draft', 'published', 'archived'],
      flexibility: ['exact', 'within_an_hour', 'same_day', 'any_day'],
      import_status: ['validated', 'applied', 'failed'],
      membership_source: ['stripe', 'complimentary'],
      membership_status: ['active', 'past_due', 'cancelling', 'lapsed', 'suspended'],
      message_kind: ['text', 'options', 'confirmation', 'system'],
      notification_kind: ['message', 'options', 'confirmation', 'reminder', 'rating_prompt'],
      option_status: ['offered', 'selected', 'declined', 'withdrawn', 'expired'],
      partner_kind: ['venue', 'group', 'agency', 'individual'],
      profile_kind: ['member', 'staff'],
      request_status: [
        'new',
        'in_progress',
        'options_sent',
        'confirmed',
        'completed',
        'unfulfilled',
        'cancelled',
      ],
      request_type: [
        'dining',
        'nightlife',
        'stay',
        'culture',
        'guide',
        'experience',
        'transport',
        'wellness',
        'shopping',
        'other',
      ],
      staff_role: ['city_concierge', 'lifestyle_manager', 'admin'],
      tag_dimension: [
        'cuisine',
        'dining_style',
        'nightlife',
        'music',
        'spend',
        'pace',
        'interest',
        'dietary',
        'vibe',
      ],
      travel_frequency: ['weekly', 'monthly', 'quarterly', 'occasionally'],
      travelling_with: ['solo', 'partner', 'friends', 'family', 'colleagues'],
      trip_purpose: ['leisure', 'business', 'celebration', 'mixed'],
      trip_status: ['upcoming', 'in_progress', 'completed', 'cancelled'],
      venue_category: ['restaurant', 'bar', 'club', 'hotel', 'museum', 'guide', 'experience'],
    },
  },
} as const;
