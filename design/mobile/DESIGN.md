---
name: "SNDQ Crimson & Navy"
description: "Modern, clean, high-contrast mobile & tablet Point of Sale (POS) design system for SNDQ POS, tailored for culinary MSMEs (UMKM kuliner)."
title: "SNDQ Crimson & Navy"
version: 2.0.0
generated: false
colors:
  primary: "#0B1749"
  on-primary: "#FFFFFF"
  primary-hover: "#14266B"
  secondary: "#525F75"
  accent: "#960807"
  on-accent: "#FFFFFF"
  accent-hover: "#B00A09"
  neutral: "#F6F7FB"
  surface: "#FFFFFF"
  on-surface: "#0B1749"
  on-surface-variant: "#475569"
  surface-dim: "#E8ECF7"
  surface-container: "#E8ECF7"
  pale-navy: "#E8ECF7"
  pale-red: "#FCEAEA"
  background: "#F6F7FB"
  text-primary: "#0B1749"
  text-secondary: "#475569"
  text-muted: "#94A3B8"
  border: "#DCE1EE"
  outline: "#DCE1EE"
  border-subtle: "#E8ECF7"
  error: "#960807"
  success: "#15803D"
  warning: "#D97706"
typography:
  display-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 48px
    fontWeight: 700
    lineHeight: 1.2
  display-lg-mobile:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 36px
    fontWeight: 700
    lineHeight: 1.25
  headline-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 32px
    fontWeight: 700
    lineHeight: 1.25
  headline-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 28px
    fontWeight: 600
    lineHeight: 1.25
  headline-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 24px
    fontWeight: 600
    lineHeight: 1.3
  title-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 20px
    fontWeight: 600
    lineHeight: 1.3
  body-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 1.5
  body-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 1.5
  label-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 1.5
rounded:
  sm: 2px
  DEFAULT: 4px
  md: 6px
  lg: 8px
  xl: 12px
  full: 9999px
spacing:
  unit: 8px
  xs: 4px
  sm: 8px
  md: 16px
  lg: 24px
  xl: 32px
motion:
  fast:
    duration: 150ms
    timingFunction: ease-out
  standard:
    duration: 250ms
    timingFunction: ease-in-out
---

# Design System Specification — SNDQ POS

## Overview

A modern, clean, high-contrast mobile & tablet Point of Sale (POS) interface for **SNDQ POS**, tailored for culinary MSMEs (UMKM kuliner). Built for fast, error-free cashier operation with clear visual hierarchy, bold pricing numbers, crisp food thumbnails, and generous touch targets.

## Color System & Rules

- **Primary Brand Color — Deep Navy (`#0B1749`)**: Used for top navigation bars, headers, active category tabs, and primary typography.
- **Accent & Primary Action Color — Crimson Red (`#960807`)**: Used strictly for high-priority Call-To-Action buttons ("Bayar", "Checkout", "Tambah Pesanan"), active cart badge counters, and key alerts.
- **Canvas Background — Cool Off-White (`#F6F7FB`)**: Used for the main screen background.
- **Surface Cards — Pure White (`#FFFFFF`)**: Paired with subtle borders (`#DCE1EE`) for food menu cards, order summary panels, and modals.
- **Soft Containers**:
  - **Pale Navy Tint (`#E8ECF7`)**: Used for selected states and subtle active container backgrounds.
  - **Pale Red Tint (`#FCEAEA`)**: Used for low-stock indicators or discount badges.
- **Offline / Sync Status Pills**:
  - **Synced (`#15803D`)**: Subtle status pill indicating offline data is synced.
  - **Pending Sync (`#D97706`)**: Subtle status pill indicating queued/pending sync state.
- **Strict Contrast Rule**: Never place `#960807` text directly on `#0B1749` backgrounds (or vice versa). Always use white (`#FFFFFF`) text on `#0B1749` and `#960807` buttons.

### Color Palette

| Role                                  | Token                   | Hex     | Swatch | Luminance | Usage                                                                                                   |
| :------------------------------------ | :---------------------- | :------ | :----: | :-------: | :------------------------------------------------------------------------------------------------------ |
| Primary Brand (Deep Navy)             | `colors.primary`        | #0B1749 |   ■    |   0.01    | Top navigation bars, headers, active category tabs, primary typography                                  |
| On-Primary                            | `colors.on-primary`     | #FFFFFF |   ■    |   1.00    | High-contrast white text on Deep Navy (`#0B1749`)                                                       |
| Primary Hover                         | `colors.primary-hover`  | #14266B |   ■    |   0.03    | Hover state for Deep Navy interactive elements                                                          |
| Secondary                             | `colors.secondary`      | #525F75 |   ■    |   0.11    | Auxiliary badges, secondary icons                                                                       |
| Accent & Primary Action (Crimson Red) | `colors.accent`         | #960807 |   ■    |   0.07    | Strictly for high-priority CTAs ("Bayar", "Checkout", "Tambah Pesanan"), active cart badges, key alerts |
| On-Accent                             | `colors.on-accent`      | #FFFFFF |   ■    |   1.00    | High-contrast white text on Crimson Red (`#960807`)                                                     |
| Accent Hover                          | `colors.accent-hover`   | #B00A09 |   ■    |   0.09    | Hover state for Crimson Red CTA buttons                                                                 |
| Canvas Background (Cool Off-White)    | `colors.background`     | #F6F7FB |   ■    |   0.93    | Main screen background                                                                                  |
| Neutral Surface                       | `colors.neutral`        | #F6F7FB |   ■    |   0.93    | Main viewport canvas and neutral backdrops                                                              |
| Surface Cards (Pure White)            | `colors.surface`        | #FFFFFF |   ■    |   1.00    | Food menu cards, order summary panels, modals                                                           |
| Soft Container (Pale Navy Tint)       | `colors.pale-navy`      | #E8ECF7 |   ■    |   0.84    | Selected states, active filter chips                                                                    |
| Soft Container (Pale Red Tint)        | `colors.pale-red`       | #FCEAEA |   ■    |   0.86    | Low-stock badges, discount badges                                                                       |
| Primary Text                          | `colors.text-primary`   | #0B1749 |   ■    |   0.01    | Headings, bold pricing numbers, primary readable content                                                |
| Secondary Text                        | `colors.text-secondary` | #475569 |   ■    |   0.09    | Subtitles, helper text, item descriptions                                                               |
| Muted Text                            | `colors.text-muted`     | #94A3B8 |   ■    |   0.36    | Placeholder text, disabled labels                                                                       |
| Border                                | `colors.border`         | #DCE1EE |   ■    |   0.76    | Subtle borders for food menu cards, order summary panels, modals                                        |
| Border Subtle                         | `colors.border-subtle`  | #E8ECF7 |   ■    |   0.84    | Inner dividers and soft container outlines                                                              |
| Error / Alert                         | `colors.error`          | #960807 |   ■    |   0.07    | Key alerts, validation errors                                                                           |
| Synced Status                         | `colors.success`        | #15803D |   ■    |   0.16    | Offline/sync readiness pill (synced)                                                                    |
| Pending Sync Status                   | `colors.warning`        | #D97706 |   ■    |   0.25    | Offline/sync readiness pill (pending sync)                                                              |

## Typography

- **Display Font**: Plus Jakarta Sans
- **Body Font**: Plus Jakarta Sans
- **Base Size**: 16px
- **Scale**: 1.25 (Major Third)
- **Pricing Emphasis**: Use bold weights (`font-bold`) and high-contrast Deep Navy (`#0B1749`) for all menu item prices and order totals.

### Typography Scale

| Level    | Font Family       | Size | Weight         | Line Height | Tailwind Class           | Usage                                  |
| :------- | :---------------- | :--- | :------------- | :---------- | :----------------------- | :------------------------------------- |
| Display  | Plus Jakarta Sans | 48px | 700 (Bold)     | 1.2         | `text-5xl font-bold`     | Hero section headlines                 |
| Headline | Plus Jakarta Sans | 28px | 600 (Semibold) | 1.25        | `text-2xl font-semibold` | Page section titles, modal headers     |
| Title    | Plus Jakarta Sans | 20px | 600 (Semibold) | 1.3         | `text-xl font-semibold`  | Card titles, order summary headers     |
| Body     | Plus Jakarta Sans | 16px | 400 (Regular)  | 1.5         | `text-base font-normal`  | Main paragraph text, menu item names   |
| Caption  | Plus Jakarta Sans | 12px | 500 (Medium)   | 1.5         | `text-xs font-medium`    | Status pills, timestamps, stock badges |

## UI Style, Layout & Spacing

- **Target Form Factors**: Mobile & tablet POS interfaces tailored for culinary MSMEs (UMKM kuliner).
- **Base Grid**: 8px baseline (`xs: 4px`, `sm: 8px`, `md: 16px`, `lg: 24px`, `xl: 32px`).
- **Tactile Cards**: Clean Pure White (`#FFFFFF`) cards with `12px` (`rounded-xl`) corners, `1px` `#DCE1EE` borders, clear food thumbnails, bold pricing numbers, and generous touch targets (minimum `44x44px`) for fast cashier operation.
- **Canvas Shelf Spacing**: 80px
- **Screen Margins**: 24px

## Elevation & Depth

- **Flat Surface (`shadow-none`)**: Base `#F6F7FB` page canvas and `#FFFFFF` cards with `#DCE1EE` borders.
- **Raised Surface (`shadow-sm` / `shadow-md`)**: Sticky order summary panels, dropdown menus, and top navigation bars.
- **Overlay Surface (`shadow-xl`)**: Modals, checkout drawers, and confirmation popovers.

## Shapes

- **Pill Radius**: `rounded-full` (9999px) for status pills, category tabs, and cart badge counters.
- **Card Radius**: `rounded-xl` (12px) for all food menu cards, order summary panels, and modals.

## Motion & Micro-interaction

- **Fast (`150ms ease-out`)**: Tactile tap feedback on menu cards, button hover states, and category tab switches.
- **Standard (`250ms ease-in-out`)**: Order drawer transitions, modal entrances, and sync pill updates.

## Voice & Content Strategy

- **Clarity First**: Use concise, action-oriented Indonesian POS labels ("Bayar", "Checkout", "Tambah Pesanan").
- **Consistent Hierarchy**: Pair clear food thumbnails with scannable item names, stock/discount badges, and bold pricing.

## Do's and Don'ts

- **Do**: Use Deep Navy (`#0B1749`) for top navigation bars, headers, active category tabs, and primary typography.
- **Do**: Reserve Crimson Red (`#960807`) strictly for high-priority CTAs ("Bayar", "Checkout", "Tambah Pesanan"), active cart badge counters, and key alerts.
- **Do**: Always use white (`#FFFFFF`) text on `#0B1749` and `#960807` buttons.
- **Do**: Include subtle status pills for offline/sync readiness (`#15803D` for synced, `#D97706` for pending sync).
- **Don't**: Never place `#960807` text directly on `#0B1749` backgrounds (or vice versa).
- **Don't**: Introduce ad-hoc hardcoded hex values or off-grid spacing when a design system token exists.

## Component Guidelines

- **Primary CTA Buttons ("Bayar", "Checkout", "Tambah Pesanan")**: `bg-accent hover:bg-accent-hover text-on-accent rounded-xl font-bold px-5 py-3 min-h-[44px]`.
- **Navigation / Active Category Tabs**: `bg-primary text-on-primary rounded-full font-semibold px-4 py-2`.
- **Food Menu Cards & Order Panels**: `bg-surface border border-border rounded-xl p-4`.
- **Selected States**: `bg-pale-navy text-primary border border-primary/20 rounded-xl`.
- **Low-Stock / Discount Badges**: `bg-pale-red text-accent rounded-full px-2.5 py-0.5 text-xs font-semibold`.
- **Sync Status Pills**: Synced uses `bg-success/10 text-success rounded-full px-2.5 py-1 text-xs font-medium`; Pending Sync uses `bg-warning/10 text-warning rounded-full px-2.5 py-1 text-xs font-medium`.
