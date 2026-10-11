import unittest

from engine import Bullet, Game, Meteor
from performance import NUMPY_ENABLED, VECTOR_ENABLED, SpatialHash, integrate


class Phase6Tests(unittest.TestCase):
    def test_dense_motion_uses_numpy_and_preserves_results(self):
        bullets = [Bullet(float(i), float(i*2), 10.0, -5.0, 1) for i in range(64)]
        used_numpy = integrate(bullets, 0.25)
        self.assertEqual(used_numpy, NUMPY_ENABLED and VECTOR_ENABLED)
        self.assertAlmostEqual(bullets[7].x, 9.5, places=5)
        self.assertAlmostEqual(bullets[7].y, 12.75, places=5)
        self.assertAlmostEqual(bullets[7].age, 0.25, places=5)

    def test_spatial_hash_finds_objects_across_cell_boundaries(self):
        enemy = Meteor(0, 127, 127, 10, 10, 1, 20, 1)
        grid = SpatialHash(128).rebuild([enemy])
        self.assertIn(enemy, list(grid.query(130, 130, 8)))

    def test_game_activates_numpy_for_dense_projectile_frame(self):
        game = Game(1)
        game.bullets = [Bullet(300, 300, 10, 0, 1) for _ in range(64)]
        game.update(1/60, firing=False)
        self.assertEqual(game.numpy_active, NUMPY_ENABLED and VECTOR_ENABLED)


if __name__ == "__main__":
    unittest.main()
