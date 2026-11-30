//------------------------------- -*- C++ -*- -------------------------------//
// Copyright G4VG contributors: see top-level COPYRIGHT file for details
// SPDX-License-Identifier: (Apache-2.0 OR MIT)
//---------------------------------------------------------------------------//
//! \file G4VGVecGeomFwd.hh
//! \brief VecGeom volume types used by G4VG, declared for the VecGeom version
//! G4VG was built with, so that clients need no VecGeom headers.
//---------------------------------------------------------------------------//
#pragma once

#include "G4VGVersion.hh"

#if G4VG_VECGEOM_VERSION >= 0x020300
// Since VecGeom 2.3 the volume classes are templates on the memory space
namespace vecgeom
{
enum class MemSpace;
template<MemSpace M>
class LogicalVolumeT;
template<MemSpace M>
class VPlacedVolumeT;
template<MemSpace M>
class VUnplacedVolumeT;
}  // namespace vecgeom

namespace g4vg
{
namespace detail
{
// Host types (MemSpace::host is 0)
using VGLogicalVolume
    = vecgeom::LogicalVolumeT<static_cast<vecgeom::MemSpace>(0)>;
using VGPlacedVolume
    = vecgeom::VPlacedVolumeT<static_cast<vecgeom::MemSpace>(0)>;
using VGUnplacedVolume
    = vecgeom::VUnplacedVolumeT<static_cast<vecgeom::MemSpace>(0)>;
}  // namespace detail
}  // namespace g4vg
#else
namespace vecgeom
{
inline namespace cxx
{
class LogicalVolume;
class VPlacedVolume;
class VUnplacedVolume;
}  // namespace cxx
}  // namespace vecgeom

namespace g4vg
{
namespace detail
{
using VGLogicalVolume = vecgeom::cxx::LogicalVolume;
using VGPlacedVolume = vecgeom::cxx::VPlacedVolume;
using VGUnplacedVolume = vecgeom::cxx::VUnplacedVolume;
}  // namespace detail
}  // namespace g4vg
#endif
